package foodsafety.implementation;

import com.mendix.core.Core;
import com.mendix.systemwideinterfaces.core.IContext;
import foodsafety.proxies.LabAnswer;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.TimeoutException;

/**
 * HTTP and JSON for the laboratory link (BR-28 to BR-33).
 * The time limit of 5 seconds covers the whole call: connecting, sending and reading the complete answer.
 */
public final class LabLink {
	private static final long LIMIT_MS = 5000;
	private static final HttpClient CLIENT = HttpClient.newBuilder().version(HttpClient.Version.HTTP_1_1)
		.connectTimeout(Duration.ofMillis(LIMIT_MS)).followRedirects(HttpClient.Redirect.NEVER).build();

	private LabLink() { }

	/** Sends one request. A body makes it a POST. No HTTP status in the answer means that no answer came in time. */
	public static LabAnswer call(IContext context, String baseUrl, String path, String body) {
		LabAnswer answer = new LabAnswer(context);
		answer.setReadable(false);
		CompletableFuture<HttpResponse<String>> pending = null;
		try {
			String base = baseUrl == null ? "" : baseUrl.trim().replaceAll("/+$", "");
			HttpRequest.Builder request = HttpRequest.newBuilder(URI.create(base + path))
				.timeout(Duration.ofMillis(LIMIT_MS)).header("Accept", "application/json");
			if (body != null) {
				request.header("Content-Type", "application/json; charset=utf-8")
					.POST(HttpRequest.BodyPublishers.ofString(body, StandardCharsets.UTF_8));
			}
			pending = CLIENT.sendAsync(request.build(), HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
			HttpResponse<String> response = pending.get(LIMIT_MS, TimeUnit.MILLISECONDS);
			answer.setHttpStatus(response.statusCode());
			answer.setBody(response.body());
		} catch (TimeoutException e) {
			pending.cancel(true);
			answer.setErrorText("No answer within 5 seconds");
		} catch (InterruptedException e) {
			Thread.currentThread().interrupt();
			answer.setErrorText("The call was interrupted");
		} catch (IllegalArgumentException e) {
			answer.setErrorText("The laboratory address is not valid");
		} catch (Exception e) {
			boolean late = e.getCause() instanceof java.net.http.HttpTimeoutException;
			answer.setErrorText(late ? "No answer within 5 seconds" : "No connection with the laboratory");
			Core.getLogger("LabLink").debug("Call failed: " + e);
		}
		return answer;
	}

	/** The message of an error answer, or a text with the status when the answer has none. */
	public static String errorMessage(String body, int status) {
		try {
			Object error = object(parse(body)).get("error");
			String message = text(object(error).get("message"));
			if (message != null && !message.isBlank()) return cut(message, 500);
		} catch (RuntimeException e) {
			Core.getLogger("LabLink").debug("No readable error text: " + e);
		}
		return "The laboratory answered with status " + status;
	}

	public static String cut(String value, int length) {
		return value == null || value.length() <= length ? value : value.substring(0, length);
	}

	public static String text(Object value) { return value instanceof String ? (String) value : null; }

	/** A number that fits a Mendix decimal, or null. */
	public static BigDecimal number(Object value) {
		if (!(value instanceof BigDecimal)) return null;
		BigDecimal number = (BigDecimal) value;
		if (number.precision() - number.scale() > 15 || number.scale() > 1000) return null;
		return number.setScale(8, RoundingMode.HALF_UP).stripTrailingZeros();
	}

	@SuppressWarnings("unchecked")
	public static Map<String, Object> object(Object value) {
		if (value instanceof Map) return (Map<String, Object>) value;
		throw new IllegalArgumentException("Not a JSON object");
	}

	public static String quote(String value) {
		StringBuilder out = new StringBuilder("\"");
		for (char c : (value == null ? "" : value).toCharArray()) {
			if (c == '"' || c == '\\') out.append('\\').append(c);
			else if (c < 0x20) out.append(String.format("\\u%04x", (int) c));
			else out.append(c);
		}
		return out.append('"').toString();
	}

	public static Object parse(String json) {
		if (json == null) throw new IllegalArgumentException("No JSON");
		Reader reader = new Reader(json);
		Object value = reader.value(0);
		reader.space();
		if (reader.at != json.length()) throw reader.wrong();
		return value;
	}

	private static final class Reader {
		private final String s;
		private int at;

		Reader(String s) { this.s = s; }

		IllegalArgumentException wrong() { return new IllegalArgumentException("Unreadable JSON at position " + at); }

		void space() { while (at < s.length() && " \t\r\n".indexOf(s.charAt(at)) >= 0) at++; }

		boolean take(char c) {
			space();
			if (at < s.length() && s.charAt(at) == c) { at++; return true; }
			return false;
		}

		void need(char c) { if (!take(c)) throw wrong(); }

		Object value(int depth) {
			if (depth > 50) throw wrong();
			space();
			if (at >= s.length()) throw wrong();
			char c = s.charAt(at);
			if (c == '{') return map(depth);
			if (c == '[') return list(depth);
			if (c == '"') return string();
			for (String word : new String[] {"true", "false", "null"}) {
				if (s.startsWith(word, at)) {
					at += word.length();
					return word.equals("null") ? null : (Object) Boolean.valueOf(word);
				}
			}
			int start = at;
			while (at < s.length() && "+-.eE0123456789".indexOf(s.charAt(at)) >= 0) at++;
			if (start == at) throw wrong();
			return new BigDecimal(s.substring(start, at));
		}

		Map<String, Object> map(int depth) {
			Map<String, Object> map = new LinkedHashMap<>();
			need('{');
			if (take('}')) return map;
			do {
				space();
				String key = string();
				need(':');
				map.put(key, value(depth + 1));
			} while (take(','));
			need('}');
			return map;
		}

		List<Object> list(int depth) {
			List<Object> list = new ArrayList<>();
			need('[');
			if (take(']')) return list;
			do { list.add(value(depth + 1)); } while (take(','));
			need(']');
			return list;
		}

		String string() {
			if (at >= s.length() || s.charAt(at) != '"') throw wrong();
			at++;
			StringBuilder out = new StringBuilder();
			while (at < s.length()) {
				char c = s.charAt(at++);
				if (c == '"') return out.toString();
				if (c != '\\') { out.append(c); continue; }
				if (at >= s.length()) break;
				char e = s.charAt(at++);
				int plain = "\"\\/bfnrt".indexOf(e);
				if (plain >= 0) out.append("\"\\/\b\f\n\r\t".charAt(plain));
				else if (e == 'u' && at + 4 <= s.length()) {
					out.append((char) Integer.parseInt(s.substring(at, at + 4), 16));
					at += 4;
				} else throw wrong();
			}
			throw wrong();
		}
	}
}

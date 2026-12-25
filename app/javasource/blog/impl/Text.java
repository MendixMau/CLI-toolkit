package blog.impl;

import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalTime;
import java.time.ZoneId;
import java.time.ZoneOffset;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Date;
import java.util.HashSet;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import java.util.regex.PatternSyntaxException;

/** Text rules taken over from the source (Apache Roller 6.1.3). No access to stored data. */
public final class Text {
	private Text() {}

	private static final byte[] SECRET = new byte[32];
	static { new java.security.SecureRandom().nextBytes(SECRET); }

	// names of the Latin-1 letters and signs 160..255, in order
	private static final String[] LATIN1 = ("nbsp iexcl cent pound curren yen brvbar sect uml copy ordf laquo not shy reg macr deg plusmn sup2 sup3 acute micro para middot cedil sup1 ordm raquo frac14 frac12 frac34 iquest "
		+ "Agrave Aacute Acirc Atilde Auml Aring AElig Ccedil Egrave Eacute Ecirc Euml Igrave Iacute Icirc Iuml ETH Ntilde Ograve Oacute Ocirc Otilde Ouml times Oslash Ugrave Uacute Ucirc Uuml Yacute THORN szlig "
		+ "agrave aacute acirc atilde auml aring aelig ccedil egrave eacute ecirc euml igrave iacute icirc iuml eth ntilde ograve oacute ocirc otilde ouml divide oslash ugrave uacute ucirc uuml yacute thorn yuml").split(" ");
	private static final Map<Integer, String> OTHER = Map.ofEntries(Map.entry(0x2013, "ndash"), Map.entry(0x2014, "mdash"), Map.entry(0x2018, "lsquo"), Map.entry(0x2019, "rsquo"),
		Map.entry(0x201A, "sbquo"), Map.entry(0x201C, "ldquo"), Map.entry(0x201D, "rdquo"), Map.entry(0x201E, "bdquo"), Map.entry(0x2020, "dagger"), Map.entry(0x2021, "Dagger"), Map.entry(0x2022, "bull"),
		Map.entry(0x2026, "hellip"), Map.entry(0x2030, "permil"), Map.entry(0x2039, "lsaquo"), Map.entry(0x203A, "rsaquo"), Map.entry(0x20AC, "euro"), Map.entry(0x2122, "trade"), Map.entry(0x152, "OElig"), Map.entry(0x153, "oelig"),
		Map.entry(0x160, "Scaron"), Map.entry(0x161, "scaron"), Map.entry(0x178, "Yuml"), Map.entry(0x2190, "larr"), Map.entry(0x2192, "rarr"), Map.entry(0x2264, "le"), Map.entry(0x2265, "ge"));

	public static String escapeHtml(String s) {
		if (s == null) return null;
		StringBuilder b = new StringBuilder(s.length() + 16);
		for (char c : s.toCharArray()) {
			if (c == '&') b.append("&amp;");
			else if (c == '<') b.append("&lt;");
			else if (c == '>') b.append("&gt;");
			else if (c == '"') b.append("&quot;");
			else if (c >= 160 && c <= 255) b.append('&').append(LATIN1[c - 160]).append(';');
			else if (OTHER.containsKey((int) c)) b.append('&').append(OTHER.get((int) c)).append(';');
			else b.append(c);
		}
		return b.toString();
	}

	public static String removeHtml(String str) {
		if (str == null) return "";
		StringBuilder ret = new StringBuilder(str.length());
		int start = 0, beginTag = str.indexOf('<'), endTag = 0;
		if (beginTag == -1) return str;
		while (beginTag >= start) {
			if (beginTag > 0) ret.append(str, start, beginTag).append(' ');
			endTag = str.indexOf('>', beginTag);
			if (endTag > -1) { start = endTag + 1; beginTag = str.indexOf('<', start); }
			else { ret.append(str.substring(beginTag)); break; }
		}
		if (endTag > -1 && endTag + 1 < str.length()) ret.append(str.substring(endTag + 1));
		return ret.toString().trim();
	}

	private static String alnum(String s) {
		StringBuilder b = new StringBuilder(s.length());
		for (char c : s.toCharArray()) b.append(Character.isLetterOrDigit(c) ? c : ' ');
		return b.toString();
	}

	public static String anchorBase(String title, String text, Date pub) {
		String base = title == null ? "" : alnum(escapeHtml(title)).trim();
		if (base.isEmpty() && text != null) base = alnum(text).trim();
		if (base.isEmpty()) return DateTimeFormatter.ofPattern("yyyyMMdd").withZone(ZoneOffset.UTC).format((pub == null ? new Date() : pub).toInstant());
		String[] w = base.toLowerCase().split("\\s+");
		return String.join("-", Arrays.copyOf(w, Math.min(5, w.length)));
	}

	public static String tags(String s) {
		if (s == null) return "";
		Set<String> r = new LinkedHashSet<>();
		for (String t : alnum(s).split("\\s+")) if (!t.isEmpty()) r.add(t.toLowerCase(Locale.ENGLISH));
		return String.join(" ", r);
	}

	private static ZoneId zone(String z) {
		return z == null || z.isBlank() ? ZoneOffset.UTC : java.util.TimeZone.getTimeZone(z).toZoneId();
	}

	public static String format(Date d, String z, String pattern) {
		return d == null ? "" : DateTimeFormatter.ofPattern(pattern, Locale.ENGLISH).withZone(zone(z)).format(d.toInstant());
	}

	public static Date parse(Date day, String clock, String z) {
		if (day == null) return null;
		LocalDate d = Instant.ofEpochMilli(day.getTime()).atZone(ZoneOffset.UTC).toLocalDate();
		Matcher m = Pattern.compile("([01]?\\d|2[0-3])[:.]([0-5]\\d)(?:[:.]([0-5]\\d))?").matcher(clock == null || clock.isBlank() ? "00:00:00" : clock.trim());
		if (!m.matches()) return null;
		LocalTime t = LocalTime.of(Integer.parseInt(m.group(1)), Integer.parseInt(m.group(2)), m.group(3) == null ? 0 : Integer.parseInt(m.group(3)));
		return Date.from(d.atTime(t).atZone(zone(z)).toInstant());
	}

	private static final Pattern EMAIL = Pattern.compile("^['_A-Za-z0-9+-]+(\\.['_A-Za-z0-9+-]+)*@([A-Za-z0-9-])+(\\.[A-Za-z0-9-]+)*(\\.[A-Za-z0-9]{2,})$");
	private static final Pattern URLFORM = Pattern.compile("^(https?|ftp)://([^\\s/?#@]+@)?([A-Za-z0-9\\u00a1-\\uffff]([A-Za-z0-9\\u00a1-\\uffff_-]*[A-Za-z0-9\\u00a1-\\uffff])?)(\\.[A-Za-z0-9\\u00a1-\\uffff]([A-Za-z0-9\\u00a1-\\uffff_-]*[A-Za-z0-9\\u00a1-\\uffff])?)*\\.?(:\\d{1,5})?([/?#][^\\s]*)?$", Pattern.CASE_INSENSITIVE);
	private static final Set<String> NO_TLD = Set.of("example", "test", "invalid", "localhost", "local");

	public static boolean valid(String kind, String v) {
		if (v == null || v.isBlank()) return false;
		switch (kind) {
		case "email": return EMAIL.matcher(v).matches();
		case "commentemail": return v.matches("[^@\\s(),:;<>\\[\\]\\\\\"\\p{Cntrl}]+@[^@\\s(),:;<>\\[\\]\\\\\"\\p{Cntrl}]+") && !v.contains("..") && !v.contains("@.") && !v.contains(".@") && !v.startsWith(".") && !v.endsWith(".");
		case "url": return URLFORM.matcher(v).matches();
		case "commenturl":
			if (!URLFORM.matcher(v).matches() || v.startsWith("ftp")) return false;
			try {
				String h = new URL(v).getHost();
				if (h.matches("\\d{1,3}(\\.\\d{1,3}){3}")) return Arrays.stream(h.split("\\.")).allMatch(p -> Integer.parseInt(p) < 256);
				int i = h.lastIndexOf('.');
				return i > 0 && h.substring(i + 1).matches("[a-z\\u00a1-\\uffff]{2,}|xn--[a-z0-9-]+") && !NO_TLD.contains(h.substring(i + 1)) && !h.contains("_");
			} catch (Exception e) { return false; }
		case "pingurl":
			try { URL u = new URL(v); return "http".equals(u.getProtocol()) && u.getHost() != null && !u.getHost().isBlank(); }
			catch (Exception e) { return false; }
		default: throw new IllegalArgumentException(kind);
		}
	}

	private static void rules(String list, List<String> words, List<Pattern> regex) {
		if (list == null) return;
		for (String line : list.split("\n")) {
			String t = line.trim();
			if (t.isEmpty() || t.startsWith("#")) continue;
			if (t.startsWith("(")) regex.add(Pattern.compile(t)); else words.add(t);
		}
	}

	public static String rulesProblem(String list) {
		try { rules(list, new ArrayList<>(), new ArrayList<>()); return ""; }
		catch (PatternSyntaxException e) { return e.getDescription() + ": " + e.getPattern(); }
	}

	private static final List<String> FILE_WORDS = new ArrayList<>();
	private static final List<Pattern> FILE_REGEX = new ArrayList<>();
	private static boolean loaded = false;

	private static synchronized void load() throws Exception {
		if (loaded) return;
		String all = Files.resource("bannedwords/bannedwordslist.txt");
		for (String line : (all == null ? "" : all).split("\r?\n")) {
			if (line.isEmpty() || line.startsWith("#")) continue;
			String rule = line.trim();
			int c = line.indexOf('#');
			if (c > 0) rule = line.substring(0, c - 1).trim();
			if (rule.indexOf('(') > -1) FILE_REGEX.add(Pattern.compile(rule)); else if (!rule.isEmpty()) FILE_WORDS.add(rule);
		}
		loaded = true;
	}

	private static boolean listed(String s, List<String> words, List<Pattern> regex) {
		if (s == null || s.isEmpty()) return false;
		for (String w : words) {
			try { if (Pattern.compile("\\b(" + w + ")\\b", Pattern.CASE_INSENSITIVE).matcher(s).find()) return true; }
			catch (PatternSyntaxException e) { if (s.contains(w)) return true; }
		}
		for (Pattern p : regex) if (p.matcher(s).find()) return true;
		return false;
	}

	public static String spam(String content, String name, String email, String url, String weblogRules, String siteRules) throws Exception {
		load();
		List<String> words = new ArrayList<>();
		List<Pattern> regex = new ArrayList<>();
		rules(siteRules, words, regex); rules(weblogRules, words, regex);
		words.addAll(FILE_WORDS); regex.addAll(FILE_REGEX);
		List<String> why = new ArrayList<>();
		if (listed(url, words, regex) || listed(email, words, regex) || listed(name, words, regex) || listed(content, words, regex)) why.add("Comment contains banned/ignored words");
		Matcher m = Pattern.compile("<a\\s*href\\s*=").matcher(content == null ? "" : content);
		int n = 0;
		while (m.find()) if (n++ > 3) { why.add("Comment has more than 3 links"); break; }
		if (content != null && content.length() > 1000) why.add("Comment has more than 1000 characters");
		return String.join("\n", why);
	}

	private static final Pattern WORD = Pattern.compile("[\\p{L}\\p{N}_\\p{M}]+(?:(?:(?<=\\p{L})['\\u2019.:\\u00b7](?=\\p{L})|(?<=\\p{N})['\\u2019.,;](?=\\p{N}))[\\p{L}\\p{N}_\\p{M}]+)*");

	private static Set<String> words(String s) {
		Set<String> r = new HashSet<>();
		if (s != null) { Matcher m = WORD.matcher(s); while (m.find()) r.add(m.group().toLowerCase(Locale.ENGLISH)); }
		return r;
	}

	public static boolean matches(String query, String title, String text, String comments) {
		Set<String> need = words(query);
		if (need.isEmpty()) return false;
		Set<String> have = words(title);
		have.addAll(words(text)); have.addAll(words(comments));
		return have.containsAll(need);
	}

	private static final Map<String, String> TYPES = Map.ofEntries(Map.entry("png", "image/png"), Map.entry("jpg", "image/jpeg"), Map.entry("jpeg", "image/jpeg"), Map.entry("jpe", "image/jpeg"), Map.entry("gif", "image/gif"), Map.entry("webp", "image/webp"), Map.entry("svg", "image/svg+xml"), Map.entry("bmp", "image/bmp"), Map.entry("ico", "image/x-icon"), Map.entry("tif", "image/tiff"), Map.entry("tiff", "image/tiff"),
		Map.entry("txt", "text/plain"), Map.entry("text", "text/plain"), Map.entry("log", "text/plain"), Map.entry("htm", "text/html"), Map.entry("html", "text/html"), Map.entry("css", "text/css"), Map.entry("csv", "text/csv"), Map.entry("xml", "text/xml"), Map.entry("js", "text/javascript"), Map.entry("md", "text/markdown"), Map.entry("json", "application/json"), Map.entry("pdf", "application/pdf"), Map.entry("zip", "application/zip"), Map.entry("gz", "application/gzip"), Map.entry("exe", "application/x-msdownload"),
		Map.entry("doc", "application/msword"), Map.entry("docx", "application/vnd.openxmlformats-officedocument.wordprocessingml.document"), Map.entry("xls", "application/vnd.ms-excel"), Map.entry("xlsx", "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"), Map.entry("ppt", "application/vnd.ms-powerpoint"), Map.entry("pptx", "application/vnd.openxmlformats-officedocument.presentationml.presentation"),
		Map.entry("mp3", "audio/mpeg"), Map.entry("wav", "audio/wav"), Map.entry("ogg", "audio/ogg"), Map.entry("m4a", "audio/mp4"), Map.entry("flac", "audio/flac"), Map.entry("mp4", "video/mp4"), Map.entry("webm", "video/webm"), Map.entry("mov", "video/quicktime"), Map.entry("avi", "video/x-msvideo"), Map.entry("mpg", "video/mpeg"), Map.entry("mpeg", "video/mpeg"));

	public static String contentType(String name) {
		int i = name == null ? -1 : name.lastIndexOf('.');
		return i < 0 ? "application/octet-stream" : TYPES.getOrDefault(name.substring(i + 1).toLowerCase(Locale.ENGLISH), "application/octet-stream");
	}

	private static String[] split(String s) {
		return s == null ? new String[0] : Arrays.stream(s.replaceAll("\\s+", "").split(",")).filter(x -> !x.isEmpty()).toArray(String[]::new);
	}

	private static boolean hit(String rule, String name, String type) {
		if (rule.indexOf('/') < 0) return name.toLowerCase().endsWith(rule.toLowerCase());
		if (rule.equals("*/*") || rule.equals(type)) return true;
		String[] r = rule.split("/"), t = type.split("/");
		return r.length > 1 && r[0].equals(t[0]) && r[1].equals("*");
	}

	public static boolean typeAllowed(String allow, String forbid, String name, String type) {
		if (type == null || type.indexOf('/') < 0 || name == null) return false;
		String[] a = split(allow), f = split(forbid);
		if (a.length > 0 && Arrays.stream(a).noneMatch(r -> hit(r, name, type))) return false;
		return Arrays.stream(f).noneMatch(r -> hit(r, name, type));
	}

	public static String hash(String s) throws Exception {
		javax.crypto.Mac m = javax.crypto.Mac.getInstance("HmacSHA256");
		m.init(new javax.crypto.spec.SecretKeySpec(SECRET, "HmacSHA256"));
		return java.util.HexFormat.of().formatHex(m.doFinal(s.getBytes(StandardCharsets.UTF_8)));
	}
}

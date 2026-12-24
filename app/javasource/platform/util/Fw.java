package platform.util;

import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.net.IDN;
import java.net.URI;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalTime;
import java.time.ZoneId;
import java.time.ZoneOffset;
import java.time.ZonedDateTime;
import java.time.format.DateTimeFormatter;
import java.util.*;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import java.util.regex.PatternSyntaxException;

/** Text, spam, time zone and address rules of the source that microflow expressions cannot express. Pure functions. */
public final class Fw {
	private Fw() { }

	private static final Map<Integer, String> ENTITIES = new HashMap<>();
	static {
		String[] latin = ("nbsp iexcl cent pound curren yen brvbar sect uml copy ordf laquo not shy reg macr deg plusmn sup2 sup3 acute micro para middot cedil sup1 ordm raquo frac14 frac12 frac34 iquest "
			+ "Agrave Aacute Acirc Atilde Auml Aring AElig Ccedil Egrave Eacute Ecirc Euml Igrave Iacute Icirc Iuml ETH Ntilde Ograve Oacute Ocirc Otilde Ouml times Oslash Ugrave Uacute Ucirc Uuml Yacute THORN szlig "
			+ "agrave aacute acirc atilde auml aring aelig ccedil egrave eacute ecirc euml igrave iacute icirc iuml eth ntilde ograve oacute ocirc otilde ouml divide oslash ugrave uacute ucirc uuml yacute thorn yuml").split(" ");
		for (int i = 0; i < latin.length; i++) ENTITIES.put(160 + i, latin[i]);
		String more = "402 fnof 913 Alpha 914 Beta 915 Gamma 916 Delta 917 Epsilon 918 Zeta 919 Eta 920 Theta 921 Iota 922 Kappa 923 Lambda 924 Mu 925 Nu 926 Xi 927 Omicron 928 Pi 929 Rho 931 Sigma 932 Tau 933 Upsilon 934 Phi 935 Chi 936 Psi 937 Omega "
			+ "945 alpha 946 beta 947 gamma 948 delta 949 epsilon 950 zeta 951 eta 952 theta 953 iota 954 kappa 955 lambda 956 mu 957 nu 958 xi 959 omicron 960 pi 961 rho 962 sigmaf 963 sigma 964 tau 965 upsilon 966 phi 967 chi 968 psi 969 omega 977 thetasym 978 upsih 982 piv "
			+ "8226 bull 8230 hellip 8242 prime 8243 Prime 8254 oline 8260 frasl 8472 weierp 8465 image 8476 real 8482 trade 8501 alefsym 8592 larr 8593 uarr 8594 rarr 8595 darr 8596 harr 8629 crarr 8656 lArr 8657 uArr 8658 rArr 8659 dArr 8660 hArr "
			+ "8704 forall 8706 part 8707 exist 8709 empty 8711 nabla 8712 isin 8713 notin 8715 ni 8719 prod 8721 sum 8722 minus 8727 lowast 8730 radic 8733 prop 8734 infin 8736 ang 8743 and 8744 or 8745 cap 8746 cup 8747 int 8756 there4 8764 sim 8773 cong 8776 asymp 8800 ne 8801 equiv 8804 le 8805 ge "
			+ "8834 sub 8835 sup 8836 nsub 8838 sube 8839 supe 8853 oplus 8855 otimes 8869 perp 8901 sdot 8968 lceil 8969 rceil 8970 lfloor 8971 rfloor 9001 lang 9002 rang 9674 loz 9824 spades 9827 clubs 9829 hearts 9830 diams "
			+ "338 OElig 339 oelig 352 Scaron 353 scaron 376 Yuml 710 circ 732 tilde 8194 ensp 8195 emsp 8201 thinsp 8204 zwnj 8205 zwj 8206 lrm 8207 rlm 8211 ndash 8212 mdash 8216 lsquo 8217 rsquo 8218 sbquo 8220 ldquo 8221 rdquo 8222 bdquo 8224 dagger 8225 Dagger 8240 permil 8249 lsaquo 8250 rsaquo 8364 euro";
		String[] m = more.split(" ");
		for (int i = 0; i < m.length; i += 2) ENTITIES.put(Integer.parseInt(m[i]), m[i + 1]);
	}

	private static String nn(String s) { return s == null ? "" : s; }

	public static String escapeHtml4(String text) {
		StringBuilder b = new StringBuilder();
		nn(text).codePoints().forEach(c -> {
			if (c == '&') b.append("&amp;"); else if (c == '<') b.append("&lt;"); else if (c == '>') b.append("&gt;"); else if (c == '"') b.append("&quot;");
			else if (ENTITIES.containsKey(c)) b.append('&').append(ENTITIES.get(c)).append(';'); else b.appendCodePoint(c);
		});
		return b.toString();
	}

	private static String lettersOnly(String s) {
		StringBuilder b = new StringBuilder();
		for (char c : nn(s).toCharArray()) b.append(Character.isLetterOrDigit(c) ? c : ' ');
		return b.toString().trim();
	}

	/** WeblogEntry.createAnchorBase: first five words of the escaped title, else of the text; empty when both hold no word. */
	public static String anchorBase(String title, String text) {
		String base = lettersOnly(escapeHtml4(title));
		if (base.isEmpty()) base = lettersOnly(text);
		if (base.isEmpty()) return "";
		String[] words = base.split("\\s+");
		return String.join("-", Arrays.copyOf(words, Math.min(5, words.length))).toLowerCase(Locale.ENGLISH);
	}

	/** kind "entry": every character that is no letter or digit splits. kind "media": only white space splits, odd characters are dropped. */
	public static String normalizeTags(String text, String kind) {
		TreeSet<String> out = new TreeSet<>();
		if ("media".equals(kind)) {
			for (String t : nn(text).split("[ ,\\n\\r\\f\\t]+")) {
				StringBuilder b = new StringBuilder();
				for (char c : t.toCharArray()) if (c != '"' && c != ',' && ((c >= 33 && c <= 126) || Character.isUnicodeIdentifierPart(c))) b.append(c);
				if (b.length() > 0) out.add(b.toString().toLowerCase(Locale.ENGLISH));
			}
		} else for (String t : lettersOnly(text).split("\\s+")) if (!t.isEmpty()) out.add(t.toLowerCase(Locale.ENGLISH));
		return String.join(" ", out);
	}

	/** Utilities.removeHTML(str, true) */
	public static String removeHtml(String str) {
		if (str == null) return "";
		StringBuilder ret = new StringBuilder();
		int start = 0, begin = str.indexOf('<'), end = 0;
		if (begin == -1) return str;
		while (begin >= start) {
			if (begin > 0) ret.append(str, start, begin).append(' ');
			end = str.indexOf('>', begin);
			if (end > -1) { start = end + 1; begin = str.indexOf('<', start); }
			else { ret.append(str.substring(begin)); break; }
		}
		if (end > -1 && end + 1 < str.length()) ret.append(str.substring(end + 1));
		return ret.toString().trim();
	}

	// ---- banned words ------------------------------------------------------------------------------------------
	private static final String[] BUNDLED = {
		"([\\w\\-_.]+\\.)?(l(so|os)tr)\\.[a-z]{2,}", "(buy)[\\w\\-_.]*online[\\w\\-_.]*\\.[a-z]{2,}", "(diet|penis)[\\w\\-_.]*(pills|enlargement)[\\w\\-_.]*\\.[a-z]{2,}",
		"(online)[\\w\\-_.]*casino[\\w\\-_.]*\\.[a-z]{2,}", "(levitra|lolita|phentermine|viagra|vig-?rx|zyban|valtex|xenical|adipex|meridia\\b)[\\w\\-_.]*\\.[a-z]{2,}",
		"(prozac|zoloft|xanax|valium|hydrocodone|vicodin|paxil|vioxx)[\\w\\-_.]*\\.[a-z]{2,}", "(ultram\\b|\\btenuate|tramadol|pheromones|phendimetrazine|ionamin|ortho.?tricyclen|retin.?a\\b)[\\w\\-_.]*\\.[a-z]{2,}",
		"(valtrex|zyrtec|\\bhgh\\b|ambien\\b|flonase|allegra|didrex|renova\\b|bontril|nexium)[\\w\\-_.]*\\.[a-z]{2,}" };

	/** Words and regular expressions of one list. A blank line between two others is a word rule that matches everything, as in the source (PROJECT.md, stage 2). */
	private static void parseList(String list, List<String> words, List<Pattern> regex) {
		if (list == null || list.isEmpty()) return;
		String[] lines = list.replace("\r", "").split("\n", -1);
		int last = lines.length;
		if (last > 0 && lines[last - 1].isEmpty()) last--;           // one line end after the last rule makes no rule
		if (last == 0 || (last == 1 && lines[0].isEmpty())) return;
		for (int i = 0; i < last; i++) {
			String t = lines[i].trim();
			if (t.startsWith("#")) continue;
			if (t.startsWith("(")) regex.add(Pattern.compile(t)); else words.add(t);
		}
	}

	/** "OK n m" or "ERROR detail" */
	public static String checkBannedList(String list) {
		List<String> w = new ArrayList<>(); List<Pattern> r = new ArrayList<>();
		try { parseList(list, w, r); } catch (PatternSyntaxException e) { return "ERROR " + e.getDescription() + ": " + e.getPattern(); }
		return "OK " + w.size() + " " + r.size();
	}

	private static boolean wordHit(String rule, String text) {
		try { return Pattern.compile("\\b(" + rule + ")\\b", Pattern.CASE_INSENSITIVE).matcher(text).find(); }
		catch (PatternSyntaxException e) { return text.contains(rule); }
	}

	/** The reasons why a comment is spam, one per line; empty when it is not; "ERROR ..." when a list holds a bad expression. */
	public static String spamReasons(String url, String email, String name, String content, String siteList, String weblogList) {
		List<String> words = new ArrayList<>(); List<Pattern> regex = new ArrayList<>();
		try { parseList(siteList, words, regex); parseList(weblogList, words, regex); }
		catch (PatternSyntaxException e) { return "ERROR " + e.getDescription() + ": " + e.getPattern(); }
		for (String b : BUNDLED) regex.add(Pattern.compile(b));
		StringBuilder out = new StringBuilder();
		search:
		for (String t : new String[] { url, email, name, content }) {
			if (t == null || t.isEmpty()) continue;
			for (Pattern p : regex) if (p.matcher(t).find()) { out.append("Comment contains banned/ignored words\n"); break search; }
			for (String w : words) if (wordHit(w, t)) { out.append("Comment contains banned/ignored words\n"); break search; }
		}
		Matcher m = Pattern.compile("<a\\s*href\\s*=").matcher(nn(content));
		int links = 0; while (m.find()) links++;
		if (links > 4) out.append("Comment has more than 3 links\n");
		String c = nn(content).replace("\r", "");
		int breaks = c.length() - c.replace("\n", "").length();
		if (c.length() + breaks > 1000) out.append("Comment has more than 1000 characters\n");
		return out.toString().trim();
	}

	// ---- addresses ---------------------------------------------------------------------------------------------
	private static final Pattern STRUTS_EMAIL = Pattern.compile("^['_a-z0-9+-]+(\\.['_a-z0-9+-]+)*@[a-z0-9-]+(\\.[a-z0-9-]+)*\\.([a-z]{2,63})$", Pattern.CASE_INSENSITIVE);

	/** kind "form": the e-mail rule of the forms. kind "comment": the looser rule for commenters (a@b is fine). kind "subscriber": may get a notification. */
	public static boolean isEmail(String value, String kind) {
		String v = nn(value);
		if ("subscriber".equals(kind)) return v.matches("^.*@.*[.].{2,}$");
		if (!"comment".equals(kind)) return STRUTS_EMAIL.matcher(v.trim()).matches();
		v = v.trim();
		String[] p = v.split("@", -1);
		if (p.length != 2 || p[0].isEmpty() || p[1].isEmpty()) return false;
		if (!p[0].matches("[^\\s()<>,;:\\\\\"\\[\\]\\p{Cntrl}]+") || p[0].startsWith(".") || p[0].endsWith(".") || p[0].contains("..")) return false;
		return p[1].matches("[\\p{L}\\p{N}-]+(\\.[\\p{L}\\p{N}-]+)*") || p[1].matches("\\[[0-9.:a-fA-F]+\\]");
	}

	private static final Set<String> TLD = new HashSet<>(Arrays.asList(("com net org edu gov mil int info biz name pro aero coop museum jobs mobi travel tel cat asia post xxx arpa app dev page blog site online store shop tech cloud io ai co me tv "
		+ "eu uk su ac academy agency art audio bank beer bike bio boats boutique build business cafe camera camp capital care careers cars casa center chat church city cleaning click clinic club coach codes coffee community company computer construction consulting contact cool country courses "
		+ "credit cruises dance data date deals delivery design diet digital direct directory discount doctor dog domains download earth education email energy engineer engineering enterprises equipment estate events exchange expert exposed express family fan farm fashion film finance financial fish fishing fit "
		+ "fitness flights flowers football forum foundation fun fund furniture gallery game games garden gift gifts glass global gmbh gold golf graphics gratis green group guide guru health healthcare help history holdings holiday horse hospital host hosting hotel house how immo industries ink institute insurance "
		+ "international investments jewelry kitchen land law lawyer lease legal life lighting limited link live loan loans lol ltd management map market marketing media memorial menu money movie network news ngo ninja one organic partners parts party pet photo photography photos pics pictures pink pizza place plumbing plus "
		+ "poker press productions properties property pub radio realty recipes red rent rentals repair report rest restaurant review reviews rocks run sale salon school science security services sex shoes show singles ski soccer social software solar solutions space sport studio style sucks supplies supply support surf surgery "
		+ "systems tattoo tax taxi team technology tennis theater tickets tips tires today tools top tours town toys trade training tube university vacations vegas ventures vet video villas vin vip vision vote voyage watch webcam website wedding wiki wine win work works world wtf xyz yachts yoga zone berlin london paris nyc tokyo amsterdam").split(" ")));
	static { for (String c : Locale.getISOCountries()) TLD.add(c.toLowerCase(Locale.ENGLISH)); }

	private static final Pattern JSP_URL = Pattern.compile("^(http|https|ftp)://[a-z0-9]+([\\-.][a-z0-9]+)*\\.[a-z]{2,5}(:[0-9]{1,5})?(/.*)?$", Pattern.CASE_INSENSITIVE);
	private static final Pattern STRUTS_URL = Pattern.compile("^(?:https?|ftp)://([a-z0-9$_.+!*'(),;?&=%-]+(:[a-z0-9$_.+!*'(),;?&=%-]+)?@)?#?((([a-z0-9]([a-z0-9-]*[a-z0-9])?\\.)*[a-z][a-z0-9-]*[a-z0-9])|(\\d{1,3}\\.){3}\\d{1,3})(:\\d+)?"
		+ "((/([a-z0-9$_.+!*'(),;:@&=-]|%[0-9a-f]{2})*)+(\\?([a-z0-9$_.+!*'(),;:@&=/-]|%[0-9a-f]{2})*)?)?(#([a-z0-9$_.+!*'(),;:@&=-]|%[0-9a-f]{2})*)?$", Pattern.CASE_INSENSITIVE);

	/** kind "comment" (commons-validator), "link" (blogroll), "image" (category), "ping" (http with a host) */
	public static boolean isUrl(String value, String kind) {
		String v = nn(value);
		switch (kind) {
		case "link": return JSP_URL.matcher(v.trim()).matches() && STRUTS_URL.matcher(v.trim()).matches();
		case "image": return STRUTS_URL.matcher(v.trim()).matches();
		case "ping": {
			Matcher m = Pattern.compile("^http://([^/?#]*)(.*)$", Pattern.CASE_INSENSITIVE).matcher(v.trim());
			if (!m.matches()) return false;
			String host = m.group(1).substring(m.group(1).lastIndexOf('@') + 1);
			Matcher port = Pattern.compile("^(.*?)(?::(\\d*))?$").matcher(host);
			return port.matches() && !port.group(1).trim().isEmpty() && port.group(1).indexOf(':') < 0;
		}
		default:
			Matcher m = Pattern.compile("^(https?)://([^/?#]*)([^?#]*)(\\?([^#]*))?(#(.*))?$", Pattern.CASE_INSENSITIVE).matcher(v);
			if (!m.matches()) return false;
			Matcher a = Pattern.compile("^(?:[a-zA-Z0-9%\\-._~!$&'()*+,;=]+(?::[a-zA-Z0-9%\\-._~!$&'()*+,;=]*)?@)?([^:\\[\\]]+)(?::(\\d{1,5}))?$").matcher(m.group(2));
			if (!a.matches() || (a.group(2) != null && Integer.parseInt(a.group(2)) > 65535)) return false;
			String host;
			try { host = IDN.toASCII(a.group(1)); } catch (IllegalArgumentException e) { return false; }
			if (host.matches("\\d{1,3}(\\.\\d{1,3}){3}")) { for (String o : host.split("\\.")) if (Integer.parseInt(o) > 255) return false; }
			else {
				if (!host.matches("(?:[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?\\.)+[A-Za-z][A-Za-z0-9-]{0,61}[A-Za-z0-9]\\.?")) return false;
				String h = host.endsWith(".") ? host.substring(0, host.length() - 1) : host;
				String t = h.substring(h.lastIndexOf('.') + 1).toLowerCase(Locale.ENGLISH);
				if (!TLD.contains(t) && !t.startsWith("xn--")) return false;
			}
			String path = m.group(3);
			if (!path.matches("(/[-\\w:@&?=+,.!/~*'%$_;()]*)?") || path.contains("//")) return false;
			try { String n = new URI(null, null, path.isEmpty() ? "/" : path, null).normalize().getPath(); if (n.startsWith("/../") || n.equals("/..")) return false; } catch (Exception e) { return false; }
			return m.group(5) == null || m.group(5).matches("\\S*");
		}
	}

	// ---- safe HTML ---------------------------------------------------------------------------------------------
	private static final Set<String> TAGS = new HashSet<>(Arrays.asList("p br b strong i em u s strike del ins ul ol li a blockquote pre code tt h1 h2 h3 h4 h5 h6 hr div span img table thead tbody tfoot tr td th caption dl dt dd sup sub small big cite q abbr acronym address center font figure figcaption".split(" ")));
	private static final Set<String> VOID = new HashSet<>(Arrays.asList("br", "hr", "img"));
	private static final Set<String> ATTRS = new HashSet<>(Arrays.asList("href src alt title width height colspan rowspan align".split(" ")));
	private static final Pattern TAG = Pattern.compile("<(/?)([a-zA-Z][a-zA-Z0-9]*)((?:\"[^\"]*\"|'[^']*'|[^'\">])*)>");
	private static final Pattern ATTR = Pattern.compile("([a-zA-Z-]+)\\s*=\\s*(\"[^\"]*\"|'[^']*'|[^\\s\"'>]+)");

	/** Keeps an allow-list of formatting tags, drops scripts with their content, closes what is open. */
	public static String safeHtml(String html) {
		String s = nn(html).replaceAll("(?is)<!--.*?(-->|$)", "").replaceAll("(?is)<(script|style|iframe|object|embed|applet|noscript|template|svg|math|title|textarea|select)\\b.*?(</\\1\\s*>|$)", "");
		StringBuilder out = new StringBuilder(); Deque<String> open = new ArrayDeque<>();
		Matcher m = TAG.matcher(s); int pos = 0;
		while (m.find()) {
			out.append(s.substring(pos, m.start()).replace("<", "&lt;")); pos = m.end();
			String t = m.group(2).toLowerCase(Locale.ENGLISH);
			if (!TAGS.contains(t)) continue;
			if (!m.group(1).isEmpty()) {
				if (VOID.contains(t) || !open.contains(t)) continue;
				String o; do { o = open.pop(); out.append("</").append(o).append('>'); } while (!o.equals(t));
				continue;
			}
			out.append('<').append(t);
			Matcher a = ATTR.matcher(m.group(3));
			while (a.find()) {
				String n = a.group(1).toLowerCase(Locale.ENGLISH), v = a.group(2);
				if (!ATTRS.contains(n)) continue;
				if (v.startsWith("\"") || v.startsWith("'")) v = v.substring(1, v.length() - 1);
				if (n.equals("href") || n.equals("src")) {
					String bare = v.replaceAll("&#[xX]?0*(9|10|13|a|d|A|D);?|&(tab|newline);", "").replaceAll("[\\s\\p{Cntrl}]", "").toLowerCase(Locale.ENGLISH);
					if (!bare.matches("(https?:|ftp:|/|#|\\?|\\.|[a-z0-9_-]+([/.?#]|$)).*") && !(n.equals("href") && bare.startsWith("mailto:"))) continue;
					if (bare.contains("&") && bare.indexOf(';') > 0 && bare.matches("^[^/?#]*&.*;.*:.*")) continue;
				}
				out.append(' ').append(n).append("=\"").append(v.replace("\"", "&quot;").replace("<", "&lt;").replace(">", "&gt;")).append('"');
			}
			if (t.equals("a")) out.append(" rel=\"nofollow\"");
			out.append('>');
			if (!VOID.contains(t)) open.push(t);
		}
		out.append(s.substring(pos).replace("<", "&lt;"));
		while (!open.isEmpty()) out.append("</").append(open.pop()).append('>');
		return out.toString();
	}

	// ---- search ------------------------------------------------------------------------------------------------
	private static final Pattern WORD = Pattern.compile("[\\p{L}\\p{N}_\\p{M}]+(?:['\u2019.:][\\p{L}\\p{N}_\\p{M}]+)*");
	private static final Map<String, String> UNESC = Map.of("&amp;", "&", "&lt;", "<", "&gt;", ">", "&quot;", "\"", "&nbsp;", " ", "&#39;", "'");

	public static List<String> words(String s) {
		List<String> out = new ArrayList<>(); Matcher m = WORD.matcher(nn(s).toLowerCase(Locale.ROOT));
		while (m.find()) out.add(m.group().replace('\u2019', '\''));
		return out;
	}
	/** True when the query has a word and every word occurs as a whole word in the texts. */
	public static boolean wordsMatch(String query, String title, String html, String comments) {
		List<String> q = words(query);
		if (q.isEmpty()) return false;
		String t = nn(html).replaceAll("(?s)<[^>]*>", " ");
		for (Map.Entry<String, String> e : UNESC.entrySet()) t = t.replace(e.getKey(), e.getValue());
		Set<String> have = new HashSet<>(words(title)); have.addAll(words(t)); have.addAll(words(comments));
		return have.containsAll(q);
	}

	// ---- time zones --------------------------------------------------------------------------------------------
	private static ZoneId zone(String id) { try { return ZoneId.of(nn(id)); } catch (Exception e) { try { return TimeZone.getTimeZone(nn(id)).toZoneId(); } catch (Exception x) { return ZoneOffset.UTC; } } }
	public static String formatInZone(Date d, String zoneId, String pattern) {
		return d == null ? "" : DateTimeFormatter.ofPattern(pattern, Locale.ENGLISH).format(d.toInstant().atZone(zone(zoneId)));
	}
	/** The moment that the clock in the zone shows the time on the day (the day is a UTC midnight). Null when there is no day or the time cannot be read. */
	public static Date momentInZone(Date day, String time, String zoneId) {
		if (day == null) return null;
		LocalDate d = day.toInstant().atZone(ZoneOffset.UTC).toLocalDate();
		Matcher m = Pattern.compile("^\\s*(\\d{1,2})(?::(\\d{1,2}))?(?::(\\d{1,2}))?\\s*$").matcher(time == null || time.trim().isEmpty() ? "0:00:00" : time);
		if (!m.matches()) return null;
		int h = Integer.parseInt(m.group(1)), mi = m.group(2) == null ? 0 : Integer.parseInt(m.group(2)), s = m.group(3) == null ? 0 : Integer.parseInt(m.group(3));
		if (h > 23 || mi > 59 || s > 59) return null;
		return Date.from(ZonedDateTime.of(d, LocalTime.of(h, mi, s), zone(zoneId)).toInstant());
	}
	public static Date dayInZone(Date moment, String zoneId) {
		return moment == null ? null : Date.from(moment.toInstant().atZone(zone(zoneId)).toLocalDate().atStartOfDay(ZoneOffset.UTC).toInstant());
	}

	// ---- uploads -----------------------------------------------------------------------------------------------
	private static final Map<String, String> MIME = new HashMap<>();
	static {
		String t = "txt text/plain htm text/html html text/html css text/css csv text/csv xml application/xml js application/javascript json application/json md text/markdown png image/png jpg image/jpeg jpeg image/jpeg gif image/gif bmp image/bmp svg image/svg+xml webp image/webp tif image/tiff tiff image/tiff ico image/x-icon "
			+ "mp3 audio/mpeg wav audio/x-wav ogg audio/ogg m4a audio/mp4 aac audio/aac flac audio/flac mp4 video/mp4 mpg video/mpeg mpeg video/mpeg mov video/quicktime avi video/x-msvideo webm video/webm m4v video/x-m4v wmv video/x-ms-wmv pdf application/pdf zip application/zip gz application/gzip tar application/x-tar jar application/java-archive "
			+ "doc application/msword docx application/vnd.openxmlformats-officedocument.wordprocessingml.document xls application/vnd.ms-excel xlsx application/vnd.openxmlformats-officedocument.spreadsheetml.sheet ppt application/vnd.ms-powerpoint pptx application/vnd.openxmlformats-officedocument.presentationml.presentation odt application/vnd.oasis.opendocument.text rtf application/rtf exe application/x-msdownload";
		String[] p = t.split(" "); for (int i = 0; i < p.length; i += 2) MIME.put(p[i], p[i + 1]);
	}
	public static String mimeOf(String name) { String n = nn(name).toLowerCase(Locale.ENGLISH); return MIME.getOrDefault(n.substring(n.lastIndexOf('.') + 1), "application/octet-stream"); }

	/** FileContentManagerImpl.checkFileType */
	public static boolean typeAllowed(String name, String type, String allowed, String forbid) {
		if (type == null || type.indexOf('/') < 0) return false;
		boolean ok = nn(allowed).replaceAll("\\s", "").isEmpty() || typeHit(name, type, allowed);
		return ok && !typeHit(name, type, forbid);
	}
	private static boolean typeHit(String name, String type, String list) {
		for (String r : nn(list).replaceAll("\\s", "").split(",")) {
			if (r.isEmpty()) continue;
			if (r.indexOf('/') < 0) { if (name.toLowerCase(Locale.ENGLISH).endsWith(r.toLowerCase(Locale.ENGLISH))) return true; continue; }
			if (r.equals("*/*") || r.equals(type)) return true;
			String[] a = r.split("/", 2), b = type.split("/", 2);
			if (a[0].equals(b[0]) && a[1].equals("*")) return true;
		}
		return false;
	}

	public static String readAll(InputStream in) throws Exception { ByteArrayOutputStream b = new ByteArrayOutputStream(); in.transferTo(b); return b.toString(StandardCharsets.UTF_8); }
	public static String readFile(Path p) throws Exception { return Files.readString(p, StandardCharsets.UTF_8); }
}

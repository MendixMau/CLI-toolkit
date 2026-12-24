#!/usr/bin/env python3
"""Java actions of the app: writes javasource/<module>/actions/*.java and scripts/03a-java.scm (the declarations). MxBuild rewrites the skeleton and keeps the user code."""
import os, re, sys
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/'
T = {'String': 'java.lang.String', 'Boolean': 'java.lang.Boolean', 'Integer': 'java.lang.Long', 'DateTime': 'java.util.Date', 'Void': 'java.lang.Boolean'}
FW = 'import platform.util.Fw;\n'; CORE = 'import com.mendix.core.Core;\n'; OBJ = 'import com.mendix.systemwideinterfaces.core.IMendixObject;\n'
A = [
 ('Platform', 'AnchorBase', 'Title:String Text:String', 'String', 'Anchor of an entry: five words of the HTML-escaped title. Expressions have no HTML escaping and no split.', FW, 'return Fw.anchorBase(this.Title, this.Text);'),
 ('Platform', 'NormalizeTags', 'Text:String Kind:String', 'String', 'Unicode-aware split into lower-case tags, sorted, without doubles. Expressions cannot split or test character classes.', FW, 'return Fw.normalizeTags(this.Text, this.Kind);'),
 ('Platform', 'RemoveHtml', 'Text:String', 'String', 'The tag removal rule of the source, tag by tag.', FW, 'return Fw.removeHtml(this.Text);'),
 ('Platform', 'SafeHtml', 'Html:String', 'String', 'Allow-list for entry HTML so that scripts cannot run.', FW, 'return Fw.safeHtml(this.Html);'),
 ('Platform', 'CheckBannedList', 'List:String', 'String', 'Compiles the regular expressions of a word list and counts the rules.', FW, 'return Fw.checkBannedList(this.List);'),
 ('Platform', 'SpamReasons', 'Url:String Email:String Name:String Content:String SiteList:String WeblogList:String', 'String', 'Matches word and regular expression rules of three lists; expressions cannot search with word boundaries.', FW, 'return Fw.spamReasons(this.Url, this.Email, this.Name, this.Content, this.SiteList, this.WeblogList);'),
 ('Platform', 'IsEmail', 'Value:String Kind:String', 'Boolean', 'E-mail rules of forms, commenters and subscribers.', FW, 'return Fw.isEmail(this.Value, this.Kind);'),
 ('Platform', 'IsUrl', 'Value:String Kind:String', 'Boolean', 'Four address rules of the source (comment, link, image, ping).', FW, 'return Fw.isUrl(this.Value, this.Kind);'),
 ('Platform', 'WordsMatch', 'Query:String Title:String Html:String Comments:String', 'Boolean', 'Whole-word search over title, text and comments.', FW, 'return Fw.wordsMatch(this.Query, this.Title, this.Html, this.Comments);'),
 ('Platform', 'FormatInZone', 'Moment:DateTime ZoneId:String Pattern:String', 'String', 'Shows a time in the time zone of a weblog; the platform formats only in the zone of the session.', FW, 'return Fw.formatInZone(this.Moment, this.ZoneId, this.Pattern);'),
 ('Platform', 'MomentInZone', 'Day:DateTime TimeText:String ZoneId:String', 'DateTime', 'Reads a day and a clock time in the time zone of a weblog.', FW, 'return Fw.momentInZone(this.Day, this.TimeText, this.ZoneId);'),
 ('Platform', 'DayInZone', 'Moment:DateTime ZoneId:String', 'DateTime', 'The day of a moment in the time zone of a weblog.', FW, 'return Fw.dayInZone(this.Moment, this.ZoneId);'),
 ('Platform', 'NewCode', '', 'String', 'Random activation code; expressions have no random UUID.', '', 'return java.util.UUID.randomUUID().toString();'),
 ('Platform', 'AppUrl', '', 'String', 'Root address of the app from the runtime settings, for links in mails.', CORE, 'String u = Core.getConfiguration().getApplicationRootUrl();\n\t\treturn u.endsWith("/") ? u.substring(0, u.length() - 1) : u;'),
 ('Platform', 'ClientAddress', '', 'String', 'Host address of the visitor; microflows cannot read the request.', '', 'return getContext().getRuntimeRequest().map(r -> r.getRemoteAddr()).orElse("");'),
 ('Platform', 'ReadThemeText', 'ThemeKey:String FileName:String', 'String', 'Reads a template text shipped in the resources folder.', FW + CORE, 'return Fw.readFile(Core.getConfiguration().getResourcesPath().toPath().resolve("themes").resolve(this.ThemeKey).resolve(this.FileName));'),
 ('Platform', 'EndSessions', 'UserName:String', 'Boolean', 'Ends the sessions of an account that was disabled; there is no microflow activity for it.', CORE + 'import com.mendix.systemwideinterfaces.core.ISession;\n', 'for (ISession s : new java.util.ArrayList<ISession>(Core.getActiveSessions()))\n\t\t\tif (this.UserName.equals(s.getUserName())) Core.logout(s);\n\t\treturn true;'),
 ('Platform', 'FillOptions', '', 'Boolean', 'Fills the lists of time zones and locales that Java knows.', CORE + OBJ + 'import java.util.*;\n', '''List<IMendixObject> out = new ArrayList<>();
		for (String id : new TreeSet<>(Arrays.asList(TimeZone.getAvailableIDs()))) {
			IMendixObject o = Core.instantiate(getContext(), "Platform.ZoneOption"); o.setValue(getContext(), "Code", id); out.add(o);
		}
		for (Locale l : Locale.getAvailableLocales()) {
			if (!l.toString().matches("[a-z]{2,3}(_[A-Z]{2})?")) continue;
			IMendixObject o = Core.instantiate(getContext(), "Platform.LocaleOption"); o.setValue(getContext(), "Code", l.toString()); o.setValue(getContext(), "Caption", l.getDisplayName(Locale.ENGLISH)); out.add(o);
		}
		Core.commit(getContext(), out);
		return true;'''),
 ('Weblogs', 'AddHit', 'Weblog:Object=Weblogs.Weblog', 'Boolean', 'Adds one to the hit count in a transaction of its own, one at a time, so that two views at the same moment both count.', CORE + OBJ + 'import com.mendix.systemwideinterfaces.core.IContext;\nimport java.util.List;\n', '''synchronized (AddHit.class) {
			IContext c = Core.createSystemContext(); c.startTransaction();
			try {
				List<IMendixObject> l = Core.createXPathQuery("//Weblogs.HitCount[Weblogs.HitCount_Weblog = $w]").setVariable("w", this.Weblog.getMendixObject().getId().toLong()).execute(c);
				IMendixObject h = l.isEmpty() ? Core.instantiate(c, "Weblogs.HitCount") : l.get(0);
				if (l.isEmpty()) h.setValue(c, "Weblogs.HitCount_Weblog", this.Weblog.getMendixObject().getId());
				Integer n = h.getValue(c, "DailyHits"); h.setValue(c, "DailyHits", (n == null ? 0 : n) + 1);
				Core.commit(c, h); c.endTransaction(); return true;
			} catch (Exception e) { c.rollbackTransaction(); throw e; }
		}'''),
 ('Weblogs', 'ParseOpml', 'File:Object=Weblogs.OpmlFile', 'List=Weblogs.OpmlLink', 'Flattens the outlines of an OPML file of any depth; an import mapping has a fixed depth.', CORE + OBJ + 'import org.w3c.dom.*;\nimport javax.xml.parsers.DocumentBuilderFactory;\nimport java.util.*;\n', '''DocumentBuilderFactory f = DocumentBuilderFactory.newInstance();
		f.setFeature("http://apache.org/xml/features/disallow-doctype-decl", true); f.setExpandEntityReferences(false);
		String text;
		try (java.io.InputStream in = Core.getFileDocumentContent(getContext(), this.File.getMendixObject())) { text = platform.util.Fw.readAll(in); }
		if (text.startsWith("\\uFEFF")) text = text.substring(1);
		javax.xml.parsers.DocumentBuilder b = f.newDocumentBuilder(); b.setErrorHandler(null);
		Element root = b.parse(new org.xml.sax.InputSource(new java.io.StringReader(text))).getDocumentElement();
		Element body = child(root);
		if (body == null) throw new IllegalArgumentException("The file has no body element.");
		List<IMendixObject> out = new ArrayList<>();
		for (Element e : kids(body)) walk(e, out);
		return out;''', '''private static Element child(Element root) { for (Element e : kids(root)) if (e.getTagName().equals("body")) return e; return null; }
	private static List<Element> kids(Element p) { List<Element> l = new ArrayList<>(); for (Node n = p.getFirstChild(); n != null; n = n.getNextSibling()) if (n instanceof Element) l.add((Element) n); return l; }
	private static String at(Element e, String n) { return e.hasAttribute(n) ? e.getAttribute(n) : null; }
	private static String or(String a, String b) { return a != null ? a : b; }
	private static String cut(String s) { return s != null && s.length() > 255 ? s.substring(0, 255) : s; }
	private void walk(Element e, List<IMendixObject> out) {
		List<Element> k = kids(e);
		if (!k.isEmpty()) { for (Element c : k) if (c.getTagName().equals("outline")) walk(c, out); return; }
		String title = or(at(e, "title"), at(e, "text")), url = or(at(e, "htmlUrl"), at(e, "url"));
		if (title == null || url == null) return;
		IMendixObject o = Core.instantiate(getContext(), "Weblogs.OpmlLink");
		o.setValue(getContext(), "Name", cut(title)); o.setValue(getContext(), "Url", cut(url)); o.setValue(getContext(), "Description", cut(or(at(e, "description"), title))); o.setValue(getContext(), "FeedUrl", cut(or(at(e, "xmlUrl"), at(e, "url"))));
		o.setValue(getContext(), "Position", out.size()); out.add(o);
	}'''),
 ('Entries', 'InspectFile', 'File:Object=Entries.MediaFile', 'Boolean', 'Content type by extension, size, width and height of an upload; the platform keeps none of them.', CORE + OBJ + FW, '''IMendixObject o = this.File.getMendixObject(); String n = o.getValue(getContext(), "Name"); String type = Fw.mimeOf(n == null ? "" : n); Integer w = -1, h = -1;
		if (type.startsWith("image/")) try (java.io.InputStream in = Core.getFileDocumentContent(getContext(), o)) {
			java.awt.image.BufferedImage i = javax.imageio.ImageIO.read(in); if (i != null) { w = i.getWidth(); h = i.getHeight(); }
		} catch (Exception e) { Core.getLogger("Entries").debug("InspectFile: not a readable image: " + e.getMessage()); }
		o.setValue(getContext(), "ContentType", type); o.setValue(getContext(), "SizeBytes", o.getValue(getContext(), "Size")); o.setValue(getContext(), "Width", w); o.setValue(getContext(), "Height", h);
		return true;'''),
 ('Entries', 'TypeAllowed', 'FileName:String ContentType:String Allowed:String Forbidden:String', 'Boolean', 'Extension and content type rules of the upload settings.', FW, 'return Fw.typeAllowed(this.FileName, this.ContentType, this.Allowed, this.Forbidden);'),
 ('Platform', 'SplitWords', 'Text:String', 'List=Platform.Word', 'Splits a text at white space and commas; expressions cannot split.', CORE + OBJ + 'import java.util.*;\n', '''List<IMendixObject> out = new ArrayList<>();
		for (String w : (this.Text == null ? "" : this.Text).split("[\\s,]+")) if (!w.isEmpty()) { IMendixObject o = Core.instantiate(getContext(), "Platform.Word"); o.setValue(getContext(), "Value", w); out.add(o); }
		return out;'''),
 ('Entries', 'CopyUpload', 'Upload:Object=Entries.UploadFile File:Object=Entries.MediaFile', 'Boolean', 'Moves the bytes of an upload into the media file record; the platform copies no contents between two file entities.', CORE + OBJ, '''IMendixObject o = this.File.getMendixObject(); String n = this.Upload.getMendixObject().getValue(getContext(), "Name");
		try (java.io.InputStream in = Core.getFileDocumentContent(getContext(), this.Upload.getMendixObject())) { Core.storeFileDocumentContent(getContext(), o, n, in); }
		return true;'''),
 ('Entries', 'FileAddress', 'File:Object=Entries.MediaFile', 'String', 'Address under which the runtime serves a stored file to those who may read it; expressions cannot read the id of an object.', OBJ, '''IMendixObject o = this.File.getMendixObject(); java.util.Date d = o.getChangedDate(getContext());
		return "/file?guid=" + o.getId().toLong() + "&changedDate=" + (d == null ? 0 : d.getTime());'''),
 ('Platform', 'FreeSeats', '', 'Boolean', 'Ends the longest idle sessions when the runtime is about to reach its limit of 6 (no licence), visitors without account first, so that the next visitor gets a page instead of an error.', CORE + 'import com.mendix.systemwideinterfaces.core.ISession;\nimport java.util.*;\n', '''List<ISession> all = new ArrayList<>(); long now = System.currentTimeMillis();
		UUID own = getContext().getSession() == null ? null : getContext().getSession().getId(); boolean atStart = own == null && SEEN.isEmpty();
		for (ISession s : Core.getActiveSessions()) if (!s.isSystemSession()) { all.add(s); SEEN.putIfAbsent(s.getId(), now); }
		if (own != null) SEEN.put(own, now);
		int total = all.size(); SEEN.keySet().retainAll(all.stream().map(ISession::getId).collect(java.util.stream.Collectors.toSet()));
		all.removeIf(s -> s.getId().equals(own));
		all.sort(Comparator.comparing((ISession s) -> SEEN.getOrDefault(s.getId(), now)));
		for (boolean guests : new boolean[] { true, false }) for (ISession s : all) {
			if (s.getUserRolesNames().contains("Guest") != guests) continue;
			long idle = now - SEEN.getOrDefault(s.getId(), now);
			if (atStart && guests || (guests ? (total >= 5 && idle > 30000 || total >= 6 && idle > 2000) : (total >= 6 && (idle > 300000 || idle > 10000 && all.stream().anyMatch(o -> o != s && o.getUserName().equals(s.getUserName()) && SEEN.getOrDefault(o.getId(), now) > SEEN.getOrDefault(s.getId(), now)))))) { Core.logout(s); total--; }
		}
		return true;''', '''/** when each session last asked for a page; the time the runtime reports is always now */
	private static final Map<UUID, Long> SEEN = new java.util.concurrent.ConcurrentHashMap<>();'''),
 ('DemoData', 'DemoPassword', '', 'String', 'Reads DEMO_PW from the environment of the start script, so that no password is stored in the model or in a settings file.', '', 'return System.getenv("DEMO_PW");'),
 ('DemoData', 'MakeFile', 'File:Object=Entries.MediaFile Text:String Width:Integer Height:Integer', 'Boolean', 'Makes the demo pictures and the demo text file.', CORE + OBJ, '''IMendixObject o = this.File.getMendixObject(); String n = o.getValue(getContext(), "Name"); byte[] data;
		if (this.Width == null || this.Width == 0) data = this.Text.getBytes(java.nio.charset.StandardCharsets.UTF_8);
		else {
			int w = this.Width.intValue(), h = this.Height.intValue(); java.awt.image.BufferedImage i = new java.awt.image.BufferedImage(w, h, java.awt.image.BufferedImage.TYPE_INT_RGB); java.awt.Graphics2D g = i.createGraphics();
			g.setPaint(new java.awt.GradientPaint(0, 0, new java.awt.Color(0xcfe0e4), 0, h, new java.awt.Color(0x1f5c70))); g.fillRect(0, 0, w, h);
			g.setColor(new java.awt.Color(0xf7f7f4)); g.fillOval(w / 8, h / 10, w / 6, w / 6); g.setColor(new java.awt.Color(0x17485a)); g.fillPolygon(new int[] { w / 5, w * 4 / 5, w * 7 / 10, w * 3 / 10 }, new int[] { h * 6 / 10, h * 6 / 10, h * 8 / 10, h * 8 / 10 }, 4); g.dispose();
			java.io.ByteArrayOutputStream b = new java.io.ByteArrayOutputStream(); javax.imageio.ImageIO.write(i, "png", b); data = b.toByteArray();
		}
		Core.storeFileDocumentContent(getContext(), o, n, new java.io.ByteArrayInputStream(data));
		return true;''')]
scm = "(import (scheme base) (mendix))\n;; Generated by scripts/gen_java.py: declarations of the Java actions\n"
dec = '# Decisions\n\n## Java actions, each with the reason why it is no microflow (app rule 7)\n\n| Action | Reason |\n|---|---|\n'
for a in A:
    m, n, ps, ret, why, imp, body = a[:7]; extra = a[7] if len(a) > 7 else ''
    P = [p.split(':') for p in ps.split()]
    def jt(t):
        if '=' in t: k, e = t.split('='); mod, ent = e.split('.'); return f'{mod.lower()}.proxies.{ent}' if k == 'Object' else 'java.util.List<IMendixObject>'
        return T[t]
    def st(t): return f'({t.split("=")[0]} {t.split("=")[1]})' if '=' in t else t
    scm += f"(create-java-action! '{m} '(java-action {m}.{n} (parameters {' '.join(f'({p} {st(t)})' for p, t in P)}) (returns {st(ret)})))\n(transform! '{m}.{n} (lambda (a) (with a 'documentation \"{why}\")))\n"
    dec += f'| {m}.{n} | {why} |\n'
    d = R + f'app/javasource/{m.lower()}/actions/'; os.makedirs(d, exist_ok=True)
    f = f'package {m.lower()}.actions;\n\nimport com.mendix.systemwideinterfaces.core.IContext;\nimport com.mendix.systemwideinterfaces.core.UserAction;\n' + imp.replace('import com.mendix.systemwideinterfaces.core.IContext;\n', '') + f'\npublic class {n} extends UserAction<{jt(ret)}>\n{{\n' + ''.join(f'\t/** @deprecated use {p}.getMendixObject() instead. */\n\tprivate final {jt(t)} {p};\n' if False else f'\tprivate final {jt(t)} {p};\n' for p, t in P)
    f += f'\n\tpublic {n}(\n\t\tIContext context' + ''.join(f',\n\t\t{jt(t)} _{p[0].lower() + p[1:]}' for p, t in P) + '\n\t)\n\t{\n\t\tsuper(context);\n' + ''.join(f'\t\tthis.{p} = _{p[0].lower() + p[1:]};\n' for p, t in P)
    f += f'\t}}\n\n\t@java.lang.Override\n\tpublic {jt(ret)} executeAction() throws Exception\n\t{{\n\t\t// BEGIN USER CODE\n\t\t{body}\n\t\t// END USER CODE\n\t}}\n\n\t/**\n\t * Returns a string representation of this action\n\t * @return a string representation of this action\n\t */\n\t@java.lang.Override\n\tpublic java.lang.String toString()\n\t{{\n\t\treturn "{n}";\n\t}}\n\n\t// BEGIN EXTRA CODE\n\t{extra}\n\t// END EXTRA CODE\n}}\n'
    if not os.path.exists(d + n + '.java') or n in sys.argv[1:]: open(d + n + '.java', 'w').write(f)  # MxBuild owns the skeleton of the files that exist
open('/tmp/03a-java.scm', 'w').write(scm)  # pasted into scripts/03-shared.scm
p = R + 'docs/progress/DECISIONS.md'; old = open(p).read() if os.path.exists(p) else ''
rest = old.split('\n## Other', 1)
open(p, 'w').write(dec + '\n## Other' + (rest[1] if len(rest) > 1 else '\n\nSee the decision register in PROJECT.md.\n'))
print(len(A), 'actions')

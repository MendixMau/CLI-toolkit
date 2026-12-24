package blog.impl;

import java.awt.Color;
import java.awt.Font;
import java.awt.Graphics2D;
import java.awt.RenderingHints;
import java.awt.image.BufferedImage;
import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Base64;
import java.util.List;
import java.util.Locale;
import java.util.TimeZone;
import java.util.TreeMap;

import javax.imageio.ImageIO;
import javax.xml.XMLConstants;
import javax.xml.parsers.DocumentBuilderFactory;

import org.w3c.dom.Element;
import org.w3c.dom.Node;

import com.mendix.core.Core;
import com.mendix.systemwideinterfaces.core.IContext;
import com.mendix.systemwideinterfaces.core.IMendixObject;

/** Files, pictures, OPML and the request address. */
public final class Files {
	private Files() {}

	public static String resource(String path) throws Exception {
		File f = new File(Core.getConfiguration().getResourcesPath(), path);
		return f.isFile() ? java.nio.file.Files.readString(f.toPath(), StandardCharsets.UTF_8) : null;
	}

	public static String remoteAddress(IContext c) {
		try {
			return c.getRuntimeRequest().map(r -> {
				String x = r.getHeader("X-Forwarded-For");
				return x != null && !x.isBlank() ? x.split(",")[0].trim() : r.getRemoteAddr();
			}).orElse("");
		} catch (Exception e) { return ""; }
	}

	public static Long length(IContext c, IMendixObject file) throws Exception {
		try (InputStream in = Core.getFileDocumentContent(c, file)) { return in == null ? 0L : in.transferTo(java.io.OutputStream.nullOutputStream()); }
	}

	public static boolean copy(IContext c, IMendixObject from, IMendixObject to) throws Exception {
		try (InputStream in = Core.getFileDocumentContent(c, from)) { Core.storeFileDocumentContent(c, to, (String) to.getValue(c, "Name"), in); }
		return true;
	}

	public static boolean writeText(IContext c, IMendixObject file, String value) throws Exception {
		String name = (String) file.getValue(c, "Name");
		Core.storeFileDocumentContent(c, file, name, new ByteArrayInputStream(value.getBytes(StandardCharsets.UTF_8)));
		return true;
	}

	public static boolean draw(IContext c, IMendixObject file, int w, int h, String label) throws Exception {
		BufferedImage img = new BufferedImage(w, h, BufferedImage.TYPE_INT_RGB);
		Graphics2D g = img.createGraphics();
		g.setColor(new Color(0xCFE3E0)); g.fillRect(0, 0, w, h);
		g.setColor(new Color(0x7FB0AB)); g.fillRect(0, h * 2 / 3, w, h / 3 + 1);
		g.setRenderingHint(RenderingHints.KEY_ANTIALIASING, RenderingHints.VALUE_ANTIALIAS_ON);
		g.setColor(new Color(0x1F524E)); g.fillPolygon(new int[] {w / 4, w * 3 / 4, w * 2 / 3, w / 3}, new int[] {h * 3 / 5, h * 3 / 5, h * 3 / 4, h * 3 / 4}, 4);
		g.fillRect(w / 2 - 2, h / 5, 4, h * 2 / 5);
		g.dispose();
		ByteArrayOutputStream o = new ByteArrayOutputStream();
		ImageIO.write(img, "png", o);
		Core.storeFileDocumentContent(c, file, (String) file.getValue(c, "Name"), new ByteArrayInputStream(o.toByteArray()));
		return true;
	}

	/** Width, height and a PNG thumbnail of at most 120 pixels; false when the file is not a picture Java can read. */
	public static boolean imageFacts(IContext c, IMendixObject file) throws Exception {
		BufferedImage img;
		try (InputStream in = Core.getFileDocumentContent(c, file)) { img = in == null ? null : ImageIO.read(in); }
		catch (Exception e) { img = null; }
		if (img == null) return false;
		int w = img.getWidth(), h = img.getHeight(), nw = w, nh = h;
		if (w > h) { if (w > 120) { nh = (int) (h * (120f / w)); nw = 120; } }
		else if (h > 120) { nw = (int) (w * (120f / h)); nh = 120; }
		BufferedImage t = new BufferedImage(Math.max(1, nw), Math.max(1, nh), BufferedImage.TYPE_INT_ARGB);
		Graphics2D g = t.createGraphics();
		g.setRenderingHint(RenderingHints.KEY_INTERPOLATION, RenderingHints.VALUE_INTERPOLATION_BILINEAR);
		g.drawImage(img, 0, 0, Math.max(1, nw), Math.max(1, nh), null); g.dispose();
		ByteArrayOutputStream o = new ByteArrayOutputStream();
		ImageIO.write(t, "png", o);
		file.setValue(c, "Width", w); file.setValue(c, "Height", h);
		file.setValue(c, "ThumbData", "data:image/png;base64," + Base64.getEncoder().encodeToString(o.toByteArray()));
		return true;
	}

	public static Long seedLists(IContext c) throws Exception {
		List<IMendixObject> all = new ArrayList<>();
		String[] zones = TimeZone.getAvailableIDs();
		Arrays.sort(zones);
		for (String z : zones) { IMendixObject o = Core.instantiate(c, "Blog.TimeZoneRef"); o.setValue(c, "Code", z); all.add(o); }
		TreeMap<String, String> locales = new TreeMap<>();
		for (Locale l : Locale.getAvailableLocales()) {
			String code = l.toString(), name = l.getDisplayName(Locale.ENGLISH);
			if (!code.isEmpty() && code.length() <= 20 && !name.isEmpty()) locales.put(name + " [" + code + "]", code);
		}
		for (var e : locales.entrySet()) { IMendixObject o = Core.instantiate(c, "Blog.LocaleRef"); o.setValue(c, "Code", e.getValue()); o.setValue(c, "Label", e.getKey()); all.add(o); }
		Core.commit(c, all);
		return (long) all.size();
	}

	private static String attr(Element e, String... names) {
		for (String n : names) if (e.hasAttribute(n)) return e.getAttribute(n);
		return null;
	}

	private static String cut(String s) { return s != null && s.length() > 255 ? s.substring(0, 255) : s; }

	private static void outline(IContext c, Element e, IMendixObject folder, List<IMendixObject> out) {
		List<Element> kids = new ArrayList<>(), outlines = new ArrayList<>();
		for (Node n = e.getFirstChild(); n != null; n = n.getNextSibling()) if (n instanceof Element k) { kids.add(k); if ("outline".equals(k.getTagName())) outlines.add(k); }
		if (!kids.isEmpty()) { for (Element k : outlines) outline(c, k, folder, out); return; }
		String title = attr(e, "title", "text"), desc = attr(e, "description"), url = attr(e, "htmlUrl", "url"), feed = attr(e, "xmlUrl", "url");
		if (desc == null) desc = title;
		if (title == null || url == null) return;
		IMendixObject b = Core.instantiate(c, "Blog.WeblogBookmark");
		b.setValue(c, "Name", cut(title)); b.setValue(c, "Description", cut(desc)); b.setValue(c, "Url", cut(url)); b.setValue(c, "FeedUrl", cut(feed));
		b.setValue(c, "Priority", out.size()); b.setValue(c, "Blog.WeblogBookmark_WeblogBookmarkFolder", folder.getId());
		out.add(b);
	}

	/** Creates the bookmarks in the folder (already stored). Returns the problem, or an empty text. */
	public static String opml(IContext c, IMendixObject file, IMendixObject folder) {
		try (InputStream in = Core.getFileDocumentContent(c, file)) {
			DocumentBuilderFactory f = DocumentBuilderFactory.newInstance();
			f.setFeature(XMLConstants.FEATURE_SECURE_PROCESSING, true);
			f.setFeature("http://xml.org/sax/features/external-general-entities", false);
			f.setFeature("http://xml.org/sax/features/external-parameter-entities", false);
			f.setFeature("http://apache.org/xml/features/nonvalidating/load-external-dtd", false);
			f.setExpandEntityReferences(false);
			var builder = f.newDocumentBuilder();
			builder.setErrorHandler(null);
			Element root = builder.parse(in).getDocumentElement(), body = null;
			for (Node n = root.getFirstChild(); n != null; n = n.getNextSibling()) if (n instanceof Element e && "body".equals(e.getTagName())) { body = e; break; }
			if (body == null) return "the file has no body element";
			List<IMendixObject> out = new ArrayList<>();
			for (Node n = body.getFirstChild(); n != null; n = n.getNextSibling()) if (n instanceof Element e) outline(c, e, folder, out);
			Core.commit(c, out);
			return "";
		} catch (Exception e) { return "this file is not valid OPML (" + e.getMessage() + ")"; }
	}
}

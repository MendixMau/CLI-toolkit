import platform.util.Fw; import java.util.*;
public class T { static int n=0,f=0; static void eq(Object a,Object b){n++; if(!Objects.equals(a,b)){f++;System.out.println("FAIL "+a+" <> "+b);} }
public static void main(String[] x){
eq(Fw.anchorBase("Fish & chips",""),"fish-amp-chips");eq(Fw.anchorBase("Café au lait",""),"caf-eacute-au-lait");eq(Fw.anchorBase("Nora's boat",""),"nora-s-boat");eq(Fw.anchorBase("Say \"hi\"",""),"say-quot-hi-quot");eq(Fw.anchorBase("Morning fog over the breakwater x",""),"morning-fog-over-the-breakwater");eq(Fw.anchorBase("!!","<p>Hello"),"p-hello");
eq(Fw.normalizeTags("New-York boats, boats","entry"),"boats new york");eq(Fw.normalizeTags("New-York \"boats\", x","media"),"boats new-york x");
eq(Fw.removeHtml("<b>a</b> b"),"a  b".trim());eq(Fw.removeHtml("x <y"),"x  <y");
eq(Fw.spamReasons("","a@b.c","","Visit BargainBoat!","bargainboat",""),"Comment contains banned/ignored words");eq(Fw.spamReasons("","a@b.c","","bargainboats","bargainboat",""),"");
eq(Fw.spamReasons("","a@b.c","","hello","a\n\nb",""),"Comment contains banned/ignored words");eq(Fw.spamReasons("","a@b.c","","viagra.com",null,null),"Comment contains banned/ignored words");eq(Fw.spamReasons("","a@b.c","","viagra","#x\n","freeyacht\n"),"");
eq(Fw.spamReasons("","a@b.c","","x".repeat(1000),"",""),"");eq(Fw.spamReasons("","a@b.c","","x".repeat(1001),"",""),"Comment has more than 1000 characters");eq(Fw.spamReasons("","a@b.c","","<a href=1><a href=1><a href=1><a href=1>","",""),"");
eq(Fw.checkBannedList("(a|b\nx").startsWith("ERROR"),true);eq(Fw.checkBannedList("(a|b)\nx\n#c"),"OK 1 1");
eq(Fw.isEmail("a@b","comment"),true);eq(Fw.isEmail("a b@c.d","comment"),false);eq(Fw.isEmail("x@localhost","form"),false);eq(Fw.isEmail("nora@example.org","form"),true);
eq(Fw.isUrl("http://example.org/a?b=c#d","comment"),true);eq(Fw.isUrl("http://localhost","comment"),false);eq(Fw.isUrl("http://","comment"),false);eq(Fw.isUrl("http://192.0.2.1:80/","comment"),true);eq(Fw.isUrl("http://a.org//b","comment"),false);
eq(Fw.isUrl("https://tides.example.org","link"),true);eq(Fw.isUrl("www.example.org","link"),false);eq(Fw.isUrl("http://localhost/x","ping"),true);eq(Fw.isUrl("https://a.org","ping"),false);eq(Fw.isUrl("http://","ping"),false);
System.out.println(Fw.safeHtml("<p onclick=x>a<script>alert(1)</script><a href=\"javascript:alert(1)\">b</a><a href='https://x.org'>c</a><img src=x onerror=alert(1)><b>d<br>1 < 2"));System.out.println(Fw.safeHtml("<a href=\"java&#115;cript:alert(1)\">b</a><a href=\"&#106;avascript:alert(1)\">b</a><scr<script>x</script>ipt>alert(1)</script>"));
eq(Fw.wordsMatch("Storm","A loaf in the storm","",""),true);eq(Fw.wordsMatch("storm","","stormproof",""),false);eq(Fw.wordsMatch("fog kelp","fog","","I saw kelp"),true);eq(Fw.wordsMatch("...","fog","",""),false);
Date d=Fw.momentInZone(Date.from(java.time.Instant.parse("2026-12-24T00:00:00Z")),"08:00","Asia/Tokyo");eq(d.toInstant().toString(),"2026-12-23T23:00:00Z");eq(Fw.formatInZone(d,"Asia/Tokyo","dd MMM yyyy HH:mm"),"24 Dec 2026 08:00");eq(Fw.dayInZone(d,"Asia/Tokyo").toInstant().toString(),"2026-12-24T00:00:00Z");
eq(Fw.typeAllowed("a.exe","application/x-msdownload","","exe"),false);eq(Fw.typeAllowed("a.png","image/png","image/*","exe"),true);eq(Fw.typeAllowed("a.txt","text/plain","png, image/*",""),false);
System.out.println((n-f)+" of "+n+" ok");}}

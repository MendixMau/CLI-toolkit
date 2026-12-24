from dsl import *
import os,re
ROOT=os.path.join(os.path.dirname(__file__),'..','app','javasource','blog')
JT={'String':'java.lang.String','Boolean':'java.lang.Boolean','Integer':'java.lang.Long','DateTime':'java.util.Date'}
# name: (params, returns, why it is Java, body)
A={
'EscapeHtml':({'Value':'String'},'String','The five HTML characters and the accented letters are replaced as the source library does; expressions have no such table','return Text.escapeHtml(Value);'),
'RemoveHtml':({'Value':'String'},'String','Scans for tags character by character, same rules as the source','return Text.removeHtml(Value);'),
'AnchorBase':({'Title':'String','EntryText':'String','PubTime':'DateTime'},'String','Unicode letter and digit test per character','return Text.anchorBase(Title, EntryText, PubTime);'),
'NormalizeTags':({'Value':'String'},'String','Unicode letter and digit test per character; returns the unique tags joined by a space','return Text.tags(Value);'),
'FormatInZone':({'Moment':'DateTime','Zone':'String','Pattern':'String'},'String','The platform formats only in the time zone of the session, a weblog has its own','return Text.format(Moment, Zone, Pattern);'),
'ParseInZone':({'Day':'DateTime','Clock':'String','Zone':'String'},'DateTime','The platform reads dates only in the time zone of the session, a weblog has its own; empty when the time is not HH:MM or HH:MM:SS','return Text.parse(Day, Clock, Zone);'),
'IsKnownZone':({'Zone':'String'},'Boolean','Reads the time zone list of the Java platform','return Zone != null && java.util.Arrays.asList(java.util.TimeZone.getAvailableIDs()).contains(Zone);'),
'IsValidAddress':({'Kind':'String','Value':'String'},'Boolean','E-mail and URL forms as the validators of the source accept them; Kind is email, commentemail, url, commenturl or pingurl','return Text.valid(Kind, Value);'),
'HasOnlyLettersAndDigits':({'Value':'String'},'Boolean','Plain character test','return Value == null || Value.matches("[A-Za-z0-9]*");'),
'BannedWordsProblem':({'Rules':'String'},'String','Compiles regular expressions; returns the problem, or empty when every rule can be read','return Text.rulesProblem(Rules);'),
'CommentProblem':({'Content':'String','Name':'String','Email':'String','Url':'String','WeblogRules':'String','SiteRules':'String'},'String','Runs the regular expressions of the banned word lists and counts links; returns why the comment is spam, or empty','return Text.spam(Content, Name, Email, Url, WeblogRules, SiteRules);'),
'MatchesAllWords':({'Words':'String','EntryTitle':'String','EntryText':'String','CommentText':'String'},'Boolean','Splits text into words with Unicode rules, whole words only','return Text.matches(Words, EntryTitle, EntryText, CommentText);'),
'ContentTypeOf':({'FileName':'String'},'String','Table of file extensions','return Text.contentType(FileName);'),
'IsTypeAllowed':({'Allowed':'String','Forbidden':'String','FileName':'String','ContentType':'String'},'Boolean','List rules with extensions and content type patterns','return Text.typeAllowed(Allowed, Forbidden, FileName, ContentType);'),
'NewCode':({},'String','Random identifier','return java.util.UUID.randomUUID().toString();'),
'RandomBelow':({'Bound':'Integer'},'Integer','Random number for the arithmetic question','return (long) new java.security.SecureRandom().nextInt(Bound.intValue());'),
'SumCode':({'Sum':'Integer','Salt':'String'},'String','Keyed hash of the answer, so the browser never holds the answer itself','return Text.hash(Sum + ":" + Salt);'),
'RemoteAddress':({},'String','Only Java can read the address of the request','return Files.remoteAddress(getContext());'),
'ReadResource':({'Path':'String'},'String','Reads a text file from the resources folder of the app (the theme files)','return Files.resource(Path);'),
'SeedReferenceLists':({},'Integer','The time zones and locales come from the Java platform','return Files.seedLists(getContext());'),
'DemoPassword':({},'String','Reads the environment of the server; the password is never in the model','return System.getenv("DEMO_PW");'),
}
OBJ={
'StoreImageFacts':({'File':'Blog.MediaFile'},'Boolean','Reads the picture: width, height and a thumbnail of at most 120 pixels','return Files.imageFacts(getContext(), File);'),
'WriteTextFile':({'File':'System.FileDocument','Value':'String'},'Boolean','Writes text into a file document (demo data)','return Files.writeText(getContext(), File, Value);'),
'DrawPicture':({'File':'System.FileDocument','Width':'Integer','Height':'Integer','Label':'String'},'Boolean','Draws a simple picture (demo data)','return Files.draw(getContext(), File, Width.intValue(), Height.intValue(), Label);'),
'FileLength':({'File':'System.FileDocument'},'Integer','The platform fills the size attribute later, the limits need it at once','return Files.length(getContext(), File);'),
'CopyContents':({'File':'System.FileDocument','Target':'System.FileDocument'},'Boolean','Copies the contents of a file document; there is no activity for it','return Files.copy(getContext(), File, Target);'),
'ImportOpml':({'File':'System.FileDocument','Folder':'Blog.WeblogBookmarkFolder'},'String','Reads OPML of any depth, which an import mapping cannot; creates the bookmarks and returns the problem, or empty','return Files.opml(getContext(), File, Folder);'),
}
T='''// This file was generated by Mendix Studio Pro.
//
// WARNING: Only the following code will be retained when actions are regenerated:
// - the import list
// - the code between BEGIN USER CODE and END USER CODE
// - the code between BEGIN EXTRA CODE and END EXTRA CODE
// Other code you write will be lost the next time you deploy the project.
// Special characters, e.g., é, ö, à, etc. are supported in comments.

package blog.actions;

import com.mendix.systemwideinterfaces.core.IContext;
import com.mendix.systemwideinterfaces.core.IMendixObject;
import com.mendix.systemwideinterfaces.core.UserAction;
import blog.impl.Text;
import blog.impl.Files;

public class %(n)s extends UserAction<%(r)s>
{
%(f)s
	public %(n)s(
		IContext context%(c)s
	)
	{
		super(context);
%(a)s	}

	@java.lang.Override
	public %(r)s executeAction() throws Exception
	{
		// BEGIN USER CODE
		%(b)s
		// END USER CODE
	}

	/**
	 * Returns a string representation of this action
	 * @return a string representation of this action
	 */
	@java.lang.Override
	public java.lang.String toString()
	{
		return "%(n)s";
	}

	// BEGIN EXTRA CODE
	// END EXTRA CODE
}
'''
os.makedirs(ROOT+'/actions',exist_ok=True); os.makedirs(ROOT+'/impl',exist_ok=True)
t="(create-folder! 'Blog \"Java\")\n"
for n,(p,r,why,b) in {**A,**OBJ}.items():
    ps=' '.join(f'({k} {v if v in JT else "(Object "+v+")"})' for k,v in p.items())
    t+=f"(create-java-action! (folder 'Blog \"Java\") '(java-action Blog.{n} (parameters {ps}) (returns {r})))\n(transform! 'Blog.{n} (lambda (x) (with x 'documentation {q(why+'.')})))\n"
    jt=lambda v: JT.get(v)
    f='';c='';a='';b2=b
    for k,v in p.items():
        lc=k[0].lower()+k[1:]
        if v in JT: f+=f'\tprivate final {JT[v]} {k};\n'; c+=f',\n\t\t{JT[v]} _{lc}'; a+=f'\t\tthis.{k} = _{lc};\n'
        else:
            cls=v.split('.')[0].lower()+'.proxies.'+v.split('.')[1]
            f+=f'\t/** @deprecated use {k}.getMendixObject() instead. */\n\t@java.lang.Deprecated(forRemoval = true)\n\tprivate final IMendixObject __{k};\n\tprivate final {cls} {k};\n'
            c+=f',\n\t\tIMendixObject _{lc}'; a+=f'\t\tthis.__{k} = _{lc};\n\t\tthis.{k} = _{lc} == null ? null : {cls}.initialize(getContext(), _{lc});\n'
            b2=re.sub(rf'\b{k}\b(?=[,)])',f'{k}.getMendixObject()',b2)
    open(f'{ROOT}/actions/{n}.java','w').write(T%dict(n=n,r=JT[r],f=f,c=c,a=a,b=b2))
t+="(filter (lambda (d) (equal? (cadr d) 'error)) (diagnostics 'Blog))\n"
write('02-java-actions',t,'Java actions: only what a microflow cannot do; each says why in its documentation')
import json
d=json.load(open(os.path.join(os.path.dirname(__file__),'domain.json'))); d.setdefault('ret',{}).update({n:v[1] for n,v in {**A,**OBJ}.items()}); json.dump(d,open(os.path.join(os.path.dirname(__file__),'domain.json'),'w'))

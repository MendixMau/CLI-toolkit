// Mendix sends a signed-in user who opens a page without the right role to the sign-in page (messageCode=403).
if (/messageCode=403/.test(location.href)) { document.getElementById("forbiddenNote").hidden = false; }

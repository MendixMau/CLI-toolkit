// A signed-in user who opens a page of another role lands here with messageCode=403: say why.
if (new URLSearchParams(window.location.search).get("messageCode") === "403") {
    document.getElementById("refusedMessage").hidden = false;
}

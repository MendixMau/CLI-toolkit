package platform.util;

import com.mendix.core.Core;
import com.mendix.externalinterface.connector.RequestHandler;
import com.mendix.m2ee.api.IMxRuntimeRequest;
import com.mendix.m2ee.api.IMxRuntimeResponse;
import com.mendix.systemwideinterfaces.core.ISession;
import java.util.*;
import java.util.concurrent.ConcurrentHashMap;

/**
 * Keeps one of the 6 sessions of a runtime without licence free, by ending sessions nobody uses.
 * Every open page of the app calls /alive/ (theme/web/js/alive.js). A session whose browser stopped calling is closed; a
 * visitor without account gets a new session at the next click, so visitors make room when all six are in use, the one that has done nothing for the longest time first.
 * The session of a signed-in user whose page is open is never ended.
 */
public final class Seats extends RequestHandler {
	private static final int LIMIT = 6;
	private static final long SILENT = 13_000, SILENT_HIDDEN = 150_000, VISITOR = 2_000, IDLE = 60_000;
	private static final Map<UUID, Long> BEAT = new ConcurrentHashMap<>(), PAGE = new ConcurrentHashMap<>();
	private static final Set<UUID> HIDDEN = ConcurrentHashMap.newKeySet();
	/** sessions ended here: a request of theirs that was still on its way must not wake them up */
	private static final Map<UUID, Long> ENDED = new ConcurrentHashMap<>();
	private static boolean registered = false;

	/** at the start of the app: visitors of the run before are gone, signed-in users may come back */
	public static synchronized void register() {
		if (registered) return;
		registered = true;
		Core.addRequestHandler("alive/", new Seats());
		for (ISession s : sessions()) if (visitor(s)) end(s);
	}

	/** a page was opened in this session */
	public static void page(ISession own) {
		if (own != null) { long now = System.currentTimeMillis(); PAGE.put(own.getId(), now); BEAT.put(own.getId(), now); }
		free(own);
	}

	private static List<ISession> sessions() {
		List<ISession> all = new ArrayList<>();
		for (ISession s : Core.getActiveSessions()) if (!s.isSystemSession()) all.add(s);
		return all;
	}
	private static boolean visitor(ISession s) { return s.getUserRolesNames().contains("Guest"); }
	private static void end(ISession s) { ENDED.put(s.getId(), System.currentTimeMillis()); Core.logout(s); BEAT.remove(s.getId()); PAGE.remove(s.getId()); HIDDEN.remove(s.getId()); }

	/**
	 * from five sessions on: ends silent visitors, then as far as a seat is needed silent signed-in users and the longest waiting visitors.
	 * Only somebody who comes in or signs in (asks) takes the seat of a visitor who is reading; otherwise a visitor who did
	 * nothing for a minute makes room.
	 */
	public static void free(ISession own) { free(own, LIMIT - 1, false); }
	private static synchronized void free(ISession own, int keep, boolean asks) {
		List<ISession> all = sessions(); long now = System.currentTimeMillis(); int total = all.size();
		Set<UUID> ids = new HashSet<>();
		for (ISession s : all) { ids.add(s.getId()); BEAT.putIfAbsent(s.getId(), now); PAGE.putIfAbsent(s.getId(), now); }
		BEAT.keySet().retainAll(ids); PAGE.keySet().retainAll(ids); HIDDEN.retainAll(ids); ENDED.values().removeIf(t -> now - t > 3_600_000);
		if (total < LIMIT - 1) return;
		all.removeIf(s -> own != null && s.getId().equals(own.getId()));
		all.sort(Comparator.comparing((ISession s) -> BEAT.getOrDefault(s.getId(), now)));
		for (Iterator<ISession> i = all.iterator(); i.hasNext();) {
			ISession s = i.next();
			if ((visitor(s) || total > keep) && now - BEAT.getOrDefault(s.getId(), now) > (HIDDEN.contains(s.getId()) ? SILENT_HIDDEN : SILENT)) { end(s); i.remove(); total--; }
		}
		all.sort(Comparator.comparing((ISession s) -> PAGE.getOrDefault(s.getId(), now)));
		for (ISession s : all) if (total > keep && visitor(s) && (asks && keep < LIMIT - 1 || now - PAGE.getOrDefault(s.getId(), now) > (asks ? VISITOR : IDLE))) { end(s); total--; }
	}

	/** asking for an ended session would bring it back from the database */
	private boolean wasEnded(IMxRuntimeRequest request) {
		String cookie = request.getCookie(getSessionCookieName());
		try { return cookie != null && ENDED.containsKey(UUID.fromString(cookie)); } catch (IllegalArgumentException e) { return false; }
	}

	@Override
	protected void processRequest(IMxRuntimeRequest request, IMxRuntimeResponse response, String path) throws Exception {
		ISession own = null;
		boolean ended = wasEnded(request);
		if (ended) response.addHeader("X-Seat", "ended");  // alive.js brings the visitor back to his page
		if (!ended) try { own = getSessionFromRequest(request); } catch (Exception e) { logger.trace("alive: no session"); }
		boolean leaves = own != null && request.getParameter("login") != null && visitor(own);
		if (leaves) { end(own); own = null; }
		// the sign-in must not carry the cookie of a session that is gone; only at the opening of the page, before anybody can sign in
		if ((leaves || ended) && request.getParameter("first") != null) response.addCookie(getSessionCookieName(), "", "/", "", 0, true);
		if (own != null) {
			response.addHeader("X-Seat", "ok");
			BEAT.put(own.getId(), System.currentTimeMillis()); own.keepAlive();
			if (request.getParameter("active") != null) PAGE.put(own.getId(), System.currentTimeMillis());
			if (request.getParameter("hidden") != null) HIDDEN.add(own.getId()); else HIDDEN.remove(own.getId());
		}
		boolean login = request.getParameter("login") != null;
		free(own, login ? LIMIT - 2 : LIMIT - 1, own == null && (request.getParameter("first") != null || login && request.getParameter("active") != null));  // signing in holds two seats for a moment
		response.setStatus(204); response.addHeader("Cache-Control", "no-store");
	}
}

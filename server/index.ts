export default {
  fetch(request: Request): Response {
    const { pathname } = new URL(request.url);
    return pathname === "/health"
      ? Response.json({ status: "ok" })
      : Response.json({ error: "not found" }, { status: 404 });
  },
};

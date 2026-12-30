// AFRIPLAY — Interface de autenticação ligada ao Supabase
(() => {
  const el = (id) => document.getElementById(id);
  const modal = el("authModal");
  const form = el("authForm");
  if (!modal || !form || typeof supabaseClient === "undefined") return;

  let mode = "login";
  const open = () => { modal.classList.remove("hidden"); el("authNotice").textContent = ""; };
  const close = () => modal.classList.add("hidden");
  const setMode = (next) => {
    mode = next;
    const signup = mode === "signup";
    el("authTitle").textContent = signup ? "Criar conta AfriPlay" : "Entrar na AfriPlay";
    el("authIntro").textContent = signup ? "Cria a tua conta gratuita para participar na AfriPlay." : "Acede à tua conta AfriPlay.";
    el("authNameWrap").classList.toggle("hidden", !signup);
    el("authName").required = signup;
    el("authPassword").autocomplete = signup ? "new-password" : "current-password";
    el("authSubmit").textContent = signup ? "Criar conta" : "Entrar";
    el("authSwitch").textContent = signup ? "Já tens conta? Iniciar sessão" : "Ainda não tens conta? Criar conta";
    el("authNotice").textContent = "";
  };
  const refresh = async (user) => {
    const button = el("authOpen");
    if (user) {
      button.textContent = "A minha conta · " + (user.user_metadata?.display_name || user.email);
      el("authSwitch").classList.add("hidden");
      el("authNameWrap").classList.add("hidden");
      el("authLogout").classList.remove("hidden");
      el("authSubmit").classList.add("hidden");
      el("authIntro").textContent = "Sessão iniciada como " + user.email;
      el("authNotice").textContent = "A tua conta está ligada à AfriPlay.";
    } else {
      button.textContent = "Entrar / Criar conta";
      el("authSwitch").classList.remove("hidden");
      el("authLogout").classList.add("hidden");
      el("authSubmit").classList.remove("hidden");
      setMode("login");
    }
  };

  el("authOpen").addEventListener("click", async () => {
    open();
    try { await refresh(await obterUtilizador()); }
    catch (_) { await refresh(null); }
  });
  el("authClose").addEventListener("click", close);
  modal.addEventListener("click", (event) => { if (event.target === modal) close(); });
  el("authSwitch").addEventListener("click", () => setMode(mode === "login" ? "signup" : "login"));
  el("authLogout").addEventListener("click", async () => {
    try {
      await terminarSessao();
      await refresh(null);
      el("authNotice").textContent = "Sessão terminada.";
    } catch (error) { el("authNotice").textContent = error.message; }
  });
  form.addEventListener("submit", async (event) => {
    event.preventDefault();
    const submit = el("authSubmit");
    submit.disabled = true;
    el("authNotice").textContent = "A processar...";
    try {
      const email = el("authEmail").value.trim();
      const password = el("authPassword").value;
      if (mode === "signup") {
        const name = el("authName").value.trim();
        const result = await registarUtilizador(name, email, password);
        if (result.session) {
          await refresh(result.user);
          el("authNotice").textContent = "Conta criada e sessão iniciada com sucesso.";
        } else {
          el("authNotice").textContent = "Conta criada. Verifica o teu email para confirmar o registo e depois inicia sessão.";
          setMode("login");
        }
      } else {
        const result = await iniciarSessao(email, password);
        await refresh(result.user);
        el("authNotice").textContent = "Sessão iniciada com sucesso.";
      }
    } catch (error) {
      el("authNotice").textContent = error.message || "Não foi possível concluir. Tenta novamente.";
    } finally { submit.disabled = false; }
  });

  supabaseClient.auth.getUser().then(({data}) => refresh(data.user)).catch(() => refresh(null));
  supabaseClient.auth.onAuthStateChange((_event, session) => refresh(session?.user || null));
  setMode("login");
})();
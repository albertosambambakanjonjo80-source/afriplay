
// AFRIPLAY — Sistema de autenticação

// Registar novo utilizador
async function registarUtilizador(nome, email, password) {
  const { data, error } = await supabaseClient.auth.signUp({
    email: email,
    password: password,
    options: {
      data: {
        display_name: nome
      },
      emailRedirectTo: "https://albertosambambakanjonjo80-source.github.io/afriplay/"
    }
  });

  if (error) {
    throw error;
  }

  return data;
}

// Iniciar sessão
async function iniciarSessao(email, password) {
  const { data, error } = await supabaseClient.auth.signInWithPassword({
    email: email,
    password: password
  });

  if (error) {
    throw error;
  }

  return data;
}

// Terminar sessão
async function terminarSessao() {
  const { error } = await supabaseClient.auth.signOut();

  if (error) {
    throw error;
  }
}

// Consultar utilizador atual
async function obterUtilizador() {
  const { data, error } = await supabaseClient.auth.getUser();

  if (error) {
    throw error;
  }

  return data.user;
}

const header = document.querySelector("[data-header]");
const form = document.querySelector("[data-lead-form]");
const note = document.querySelector("[data-form-note]");

const syncHeader = () => {
  header?.classList.toggle("is-scrolled", window.scrollY > 28);
};

window.addEventListener("scroll", syncHeader, { passive: true });
syncHeader();

form?.addEventListener("submit", (event) => {
  event.preventDefault();
  const data = new FormData(form);
  const name = data.get("name") || "Gracias";
  note.textContent = `${name}, demo registrada localmente. Luego conectamos este formulario a correo o CRM.`;
  form.reset();
});

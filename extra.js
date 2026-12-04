// KaTeX renders before load. Make only the equations that overflow keyboard
// focusable, and update that state when the page or equation changes size.
window.addEventListener("load", () => {
  const equations = document.querySelectorAll(".katex-display");

  const update = (equation) => {
    if (equation.scrollWidth > equation.clientWidth + 1) {
      equation.tabIndex = 0;
      equation.setAttribute("role", "group");
      equation.setAttribute("aria-label", "Equation (scroll horizontally to read)");
    } else {
      equation.removeAttribute("tabindex");
      equation.removeAttribute("role");
      equation.removeAttribute("aria-label");
    }
  };

  equations.forEach(update);

  if ("ResizeObserver" in window) {
    const observer = new ResizeObserver(() => equations.forEach(update));
    equations.forEach((equation) => {
      observer.observe(equation);
      if (equation.firstElementChild) {
        observer.observe(equation.firstElementChild);
      }
    });
  } else {
    window.addEventListener("resize", () => equations.forEach(update));
  }
});

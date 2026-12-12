document.addEventListener("DOMContentLoaded", () => {
  const buttons = document.querySelectorAll("button[data-copy]");

  for (const button of buttons) {
    button.addEventListener("click", () => {
      window.clearTimeout(Number(button.dataset.lastCopy));

      const copyText = button.dataset.copy;
      navigator.clipboard?.writeText(copyText);

      const copyIcon = button.querySelector(".copy");
      const checkIcon = button.querySelector(".check");

      copyIcon.style.display = "none";
      checkIcon.style.display = "inline";

      button.dataset.lastCopy = window.setTimeout(() => {
        copyIcon.style.display = "inline";
        checkIcon.style.display = "none";
      }, 750);
    });
  }
});

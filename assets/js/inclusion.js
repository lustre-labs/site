const SVG_NS = "http://www.w3.org/2000/svg";

const emojis = [
  { emoji: "🏳️‍⚧️", label: "transgender pride flag" },
  { emoji: "🏳️‍🌈", label: "rainbow pride flag" },
  { emoji: "👩‍❤️‍💋‍👩", label: "two women kissing" },
  { emoji: "👨‍❤️‍👨", label: "two men in love" },
  { emoji: "🇮🇹", label: "Italian flag" },
  { emoji: "🌈", label: "rainbow" },
];
const colours = [
  "light-dark(var(--colour-blue-600), var(--colour-blue-400))",
  "light-dark(var(--colour-teal-400), var(--colour-teal-400))",
  "light-dark(var(--colour-orange-400), var(--colour-orange-400))",
  "light-dark(var(--colour-red-500), var(--colour-red-400))",
];

const angleTolerance = Math.PI / 3;
const narrowBreakpoint = 640;
const wideBreakpoint = 1280;

let lastEmoji = null;
let lastColour = null;
let lastAngle = null;

document.addEventListener("DOMContentLoaded", () => {
  const svg = document.createElementNS(SVG_NS, "svg");

  svg.setAttribute("width", "0");
  svg.setAttribute("height", "0");
  svg.setAttribute("aria-hidden", "true");
  svg.style.position = "absolute";
  svg.innerHTML = `
    <filter id="sticker" x="-30%" y="-30%" width="160%" height="160%" color-interpolation-filters="sRGB">
      <feMorphology in="SourceAlpha" operator="dilate" radius="5" result="grown" />
      <feGaussianBlur in="grown" stdDeviation="1.5" result="soft" />
      <feComponentTransfer in="soft" result="border">
        <feFuncA type="linear" slope="8" intercept="-3" />
      </feComponentTransfer>
      <feFlood flood-color="#fff" result="white" />
      <feComposite in="white" in2="border" operator="in" result="outline" />
      <feGaussianBlur in="border" stdDeviation="3" result="blur" />
      <feOffset in="blur" dx="0" dy="3" result="offset" />
      <feFlood flood-color="#000" flood-opacity="0.3" />
      <feComposite in2="offset" operator="in" result="shadow" />
      <feMerge>
        <feMergeNode in="shadow" />
        <feMergeNode in="outline" />
        <feMergeNode in="SourceGraphic" />
      </feMerge>
    </filter>`;

  document.body.appendChild(svg);

  const title = document.querySelector("h1");
  const headingText = title.textContent.trim();

  title.setAttribute("aria-label", headingText);

  const status = document.createElement("div");
  status.setAttribute("role", "status");
  status.setAttribute("aria-live", "polite");
  status.setAttribute("aria-atomic", "true");
  status.className = "visually-hidden";
  title.after(status);

  const content = title.firstChild;
  const match = content.textContent.match(/\byou\b/);
  const rest = content.splitText(match.index);
  rest.splitText(match[0].length);

  const word = document.createElement("button");
  word.type = "button";
  word.textContent = match[0];
  // The visible label "you" stays contained in the accessible name, and the
  // suffix explains what the button does for AT users tabbing to it.
  word.setAttribute("aria-label", `${match[0]}, celebrate with pride`);
  word.title = "Click to celebrate with pride";
  word.style.cursor = "pointer";
  word.style.display = "inline-block";
  rest.replaceWith(word);

  const reduceMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;

  word.addEventListener("click", () => {
    word.style.color = pickColour();

    const { emoji, label } = pickEmoji();

    status.textContent = "";
    requestAnimationFrame(() => {
      status.textContent = `${label}!`;
    });

    const rect = word.getBoundingClientRect();
    const el = makeSticker(emoji);
    const cx = rect.left + rect.width / 2;
    const cy = rect.top + rect.height / 2;

    Object.assign(el.style, {
      left: cx + "px",
      top: cy + "px",
    });

    document.body.appendChild(el);

    if (reduceMotion) {
      return void el
        .animate([{ opacity: 0 }, { opacity: 1 }], {
          duration: 150,
          fill: "both",
        })
        .finished.finally(() => {
          setTimeout(() => {
            el.animate([{ opacity: 1 }, { opacity: 0 }], {
              duration: 300,
              fill: "both",
            }).onfinish = () => el.remove();
          }, 600);
        });
    }

    const angle = pickAngle();
    const speed = 150 + Math.random() * 250;
    const dx = Math.cos(angle) * speed;
    const dy = Math.sin(angle) * speed;
    const spin = (Math.random() - 0.5) * 720;

    const duration = 600 + Math.random() * 600;
    const delay = 500;

    el.animate(
      [
        { transform: "translate(-50%, -50%) rotate(0deg)" },
        { transform: `translate(calc(-50% + ${dx}px), calc(-50% + ${dy}px)) rotate(${spin}deg)` },
      ],
      { duration: duration + delay / 2, easing: "cubic-bezier(0.1, 0.7, 0.3, 1)", fill: "forwards" },
    );

    el.animate([{ opacity: 1 }, { opacity: 0 }], {
      duration,
      delay,
      easing: "ease-in",
      fill: "both",
    }).finished.finally(() => el.remove());
  });
});

const pickColour = () => {
  let index = Math.floor(Math.random() * colours.length);

  if (index === lastColour) {
    index = (index + 1) % colours.length;
  }

  return colours[(lastColour = index)];
};

const angleDifference = (a, b) => {
  const difference = Math.abs(a - b) % (Math.PI * 2);
  return Math.min(difference, Math.PI * 2 - difference);
};

const pickAngle = () => {
  // On narrower displays we don't want the full 360 degrees spread for the angle
  // because the emoji can easily fly off the screen to the left. At the narrow
  // breakpoint only a 180 degree cone is used, as the display widens that scales
  // up to eventually the full 360.
  const scale = Math.min(Math.max((window.innerWidth - narrowBreakpoint) / (wideBreakpoint - narrowBreakpoint), 0), 1);
  const spread = Math.PI + (Math.PI * 2 - Math.PI) * scale;

  let angle = (Math.random() - 0.5) * spread;

  while (lastAngle !== null && angleDifference(angle, lastAngle) < angleTolerance) {
    angle = (Math.random() - 0.5) * spread;
  }

  return (lastAngle = angle);
};

const pickEmoji = () => {
  let index = Math.floor(Math.random() * emojis.length);

  if (index === lastEmoji) {
    index = (index + 1) % emojis.length;
  }

  return emojis[(lastEmoji = index)];
};

const makeSticker = (emoji) => {
  const el = document.createElementNS(SVG_NS, "svg");
  el.setAttribute("class", "sticker");
  el.setAttribute("viewBox", "0 0 100 100");
  el.setAttribute("width", "96");
  el.setAttribute("height", "96");
  el.setAttribute("aria-hidden", "true");

  const text = document.createElementNS(SVG_NS, "text");
  text.setAttribute("x", "50");
  text.setAttribute("y", "50");
  text.setAttribute("font-size", "3rem");
  text.setAttribute("text-anchor", "middle");
  text.setAttribute("dominant-baseline", "central");
  text.setAttribute("filter", "url(#sticker)");
  text.textContent = emoji;
  el.appendChild(text);

  return el;
};

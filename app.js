const DIGRAMS = ["ch", "au", "on", "oi", "ou", "ai", "in", "an"];

const FRENCH_WORDS = [
  "chat",
  "chien",
  "maman",
  "papa",
  "lapin",
  "piano",
  "velo",
  "ours",
  "panda",
  "bonbon",
  "cheval",
  "moto",
  "mur",
  "bus",
  "vis",
  "fil",
  "cle",
  "bol",
  "ananas",
  "orange",
  "soleil",
  "nuage",
  "avion",
  "camion",
  "tapis",
  "robot",
  "doudou",
  "fleur",
  "chaise",
  "table",
  "bouche",
  "main",
  "train",
  "grain",
  "pain",
  "souris",
  "poisson",
  "maison",
  "canard",
  "ballon",
  "cahier",
  "raisin",
  "brique",
  "crocodile",
  "pirate",
  "arc",
  "bateau",
  "cochon",
  "mouton",
  "oiseau",
  "voiture",
  "licorne",
  "dinosaure",
  "banane",
  "citron",
  "ancre",
  "orchestre",
  "bonjour",
  "pirouette",
  "champion",
  "trottinette",
  "chateau",
  "moulin",
  "dauphin",
  "coin",
  "soir",
  "chocolat",
  "chausson",
  "mouche",
  "jardin",
  "sapin",
  "patin",
  "magicien",
  "ourson"
];

const vowels = new Set(["a", "e", "i", "o", "u", "y"]);

const normalLine = document.getElementById("word-normal");
const upperLine = document.getElementById("word-upper");
const input = document.getElementById("typing-input");
const status = document.getElementById("status");
const nextBtn = document.getElementById("next-btn");
const difficultyRange = document.getElementById("difficulty-range");
const difficultyValue = document.getElementById("difficulty-value");
const difficultyDown = document.getElementById("difficulty-down");
const difficultyUp = document.getElementById("difficulty-up");

const MIN_WORD_LENGTH = 3;
const MIN_MAX_LENGTH = 4;
const MAX_MAX_LENGTH = 7;

let currentWord = "";
let queue = [];
let maxWordLength = MIN_MAX_LENGTH;

function shuffle(source) {
  const arr = [...source];
  for (let i = arr.length - 1; i > 0; i -= 1) {
    const j = Math.floor(Math.random() * (i + 1));
    [arr[i], arr[j]] = [arr[j], arr[i]];
  }
  return arr;
}

function getAllowedWords() {
  return FRENCH_WORDS.filter((word) => {
    const size = word.length;
    if (size < MIN_WORD_LENGTH) {
      return false;
    }
    if (maxWordLength >= MAX_MAX_LENGTH) {
      return true;
    }
    return size <= maxWordLength;
  });
}

function resetQueue() {
  const allowedWords = getAllowedWords();
  queue = shuffle(allowedWords.length > 0 ? allowedWords : FRENCH_WORDS);
}

function formatDifficultyLabel() {
  if (maxWordLength >= MAX_MAX_LENGTH) {
    return "3-7+ lettres";
  }
  return `3-${maxWordLength} lettres`;
}

function renderDifficulty() {
  difficultyRange.value = String(maxWordLength);
  difficultyValue.textContent = formatDifficultyLabel();
  difficultyDown.disabled = maxWordLength <= MIN_MAX_LENGTH;
  difficultyUp.disabled = maxWordLength >= MAX_MAX_LENGTH;
}

function setDifficulty(newMaxLength) {
  const bounded = Math.max(MIN_MAX_LENGTH, Math.min(MAX_MAX_LENGTH, newMaxLength));
  if (bounded === maxWordLength) {
    return;
  }
  maxWordLength = bounded;
  renderDifficulty();
  resetQueue();
  nextWord();
}

function nextWord() {
  if (queue.length === 0) {
    resetQueue();
  }

  const candidate = queue.shift();
  if (candidate === currentWord && queue.length > 0) {
    currentWord = queue.shift();
    queue.push(candidate);
  } else {
    currentWord = candidate;
  }

  input.value = "";
  status.textContent = "";
  status.className = "status";
  renderCurrentWord();
  input.focus();
}

function toTokens(word) {
  const lower = word.toLowerCase();
  const tokens = [];
  let i = 0;

  while (i < lower.length) {
    const pair = lower.slice(i, i + 2);

    if (DIGRAMS.includes(pair)) {
      tokens.push({
        text: word.slice(i, i + 2),
        kind: "digram",
        start: i,
        end: i + 2
      });
      i += 2;
      continue;
    }

    const char = lower[i];
    tokens.push({
      text: word[i],
      kind: vowels.has(char) ? "vowel" : "consonant",
      start: i,
      end: i + 1
    });
    i += 1;
  }

  return tokens;
}

function buildWordLine(container, displayedWord, typedValue) {
  container.innerHTML = "";
  const tokens = toTokens(displayedWord);
  const typedLength = typedValue.length;
  const lowerDisplayed = displayedWord.toLowerCase();
  const lowerTyped = typedValue.toLowerCase();

  tokens.forEach((token) => {
    const span = document.createElement("span");
    span.classList.add("token", token.kind);
    span.textContent = token.text;

    if (typedLength >= token.end) {
      const typedChunk = lowerTyped.slice(token.start, token.end);
      const wordChunk = lowerDisplayed.slice(token.start, token.end);
      if (typedChunk === wordChunk) {
        span.classList.add("done");
      } else {
        span.classList.add("wrong");
      }
    } else if (typedLength > token.start && typedLength < token.end) {
      span.classList.add("current");
    } else if (typedLength === token.start) {
      span.classList.add("current");
    }

    container.appendChild(span);
  });
}

function renderCurrentWord() {
  const typed = input.value;
  buildWordLine(normalLine, currentWord, typed);
  buildWordLine(upperLine, currentWord.toUpperCase(), typed);
}

function updateTypingState() {
  const typed = input.value;
  renderCurrentWord();

  const lowerWord = currentWord.toLowerCase();
  const lowerTyped = typed.toLowerCase();

  if (!typed) {
    status.textContent = "";
    status.className = "status";
    return;
  }

  if (lowerWord.startsWith(lowerTyped)) {
    status.textContent = "Super, continue !";
    status.className = "status";
  } else {
    status.textContent = "Presque ! Regarde les lettres colorees.";
    status.className = "status error";
  }

  if (lowerTyped === lowerWord) {
    status.textContent = "Bravo ! Mot suivant...";
    status.className = "status ok";
    setTimeout(nextWord, 650);
  }
}

input.addEventListener("input", updateTypingState);
nextBtn.addEventListener("click", nextWord);
difficultyRange.addEventListener("input", (event) => {
  setDifficulty(Number(event.target.value));
});
difficultyDown.addEventListener("click", () => {
  setDifficulty(maxWordLength - 1);
});
difficultyUp.addEventListener("click", () => {
  setDifficulty(maxWordLength + 1);
});

window.addEventListener("load", () => {
  renderDifficulty();
  resetQueue();

  // Randomize first pick on every reload.
  const randomStart = Math.floor(Math.random() * queue.length);
  queue = queue.slice(randomStart).concat(queue.slice(0, randomStart));

  nextWord();
});

const TRIGRAMS = [
  "aen",
  "aim",
  "ain",
  "aon",
  "aou",
  "eau",
  "eim",
  "ein",
  "ign",
  "ill",
  "oeu",
  "oin",
  "sch"
];

const DIGRAMS = [
  "ae",
  "ai",
  "am",
  "an",
  "au",
  "ay",
  "ch",
  "ei",
  "em",
  "en",
  "eu",
  "ey",
  "ge",
  "gn",
  "gu",
  "il",
  "im",
  "in",
  "ll",
  "ng",
  "oe",
  "oi",
  "om",
  "on",
  "ou",
  "ph",
  "qu",
  "sh",
  "ss",
  "ue",
  "um",
  "un",
  "ym",
  "yn",
  "zz"
];

const CONTEXTUAL_NASAL_POLYGRAMS = new Set([
  "am",
  "an",
  "em",
  "en",
  "im",
  "in",
  "om",
  "on",
  "um",
  "un",
  "ym",
  "yn",
  "aim",
  "ain",
  "eim",
  "ein",
  "oin",
  "aen",
  "aon"
]);

const FRENCH_WORDS = [
  "abeille",
  "abricot",
  "acrobate",
  "aigle",
  "album",
  "chat",
  "chien",
  "maman",
  "papa",
  "papi",
  "mamie",
  "tonton",
  "tata",
  "bebe",
  "frere",
  "soeur",
  "lapin",
  "renard",
  "zebre",
  "girafe",
  "lion",
  "tigre",
  "singe",
  "koala",
  "poule",
  "coq",
  "poussin",
  "vache",
  "veau",
  "cochon",
  "mouton",
  "chevre",
  "cheval",
  "ane",
  "lama",
  "loup",
  "ours",
  "ourson",
  "baleine",
  "requin",
  "pieuvre",
  "poisson",
  "dauphin",
  "crabe",
  "tortue",
  "grenouille",
  "canard",
  "cygne",
  "hibou",
  "chouette",
  "papillon",
  "fourmi",
  "escargot",
  "piano",
  "guitare",
  "tambour",
  "flute",
  "velo",
  "trottinette",
  "patin",
  "scooter",
  "bus",
  "train",
  "avion",
  "bateau",
  "camion",
  "voiture",
  "moto",
  "tracteur",
  "fusee",
  "robot",
  "licorne",
  "dinosaure",
  "panda",
  "bonbon",
  "gateau",
  "biscuit",
  "chocolat",
  "glace",
  "yaourt",
  "fromage",
  "beurre",
  "pain",
  "banane",
  "pomme",
  "poire",
  "orange",
  "citron",
  "raisin",
  "fraise",
  "cerise",
  "melon",
  "kiwi",
  "ananas",
  "tomate",
  "carotte",
  "salade",
  "haricot",
  "soupe",
  "pizza",
  "pates",
  "riz",
  "oeuf",
  "lait",
  "eau",
  "mur",
  "porte",
  "fenetre",
  "toit",
  "sol",
  "table",
  "chaise",
  "canape",
  "lit",
  "oreiller",
  "drap",
  "couette",
  "tapis",
  "lampe",
  "cuisine",
  "douche",
  "savon",
  "brosse",
  "serviette",
  "jardin",
  "arbre",
  "fleur",
  "herbe",
  "terre",
  "sable",
  "nuage",
  "pluie",
  "neige",
  "soleil",
  "lune",
  "etoile",
  "vent",
  "orage",
  "arc",
  "arcenciel",
  "mer",
  "riviere",
  "lac",
  "ile",
  "montagne",
  "foret",
  "vis",
  "fil",
  "cle",
  "bol",
  "cube",
  "balle",
  "ballon",
  "cerfvolant",
  "puzzle",
  "train",
  "poupee",
  "doudou",
  "peluche",
  "livre",
  "histoire",
  "crayon",
  "stylo",
  "gomme",
  "cahier",
  "cartable",
  "ecole",
  "classe",
  "maitre",
  "copain",
  "copine",
  "chanson",
  "danse",
  "photo",
  "dessin",
  "peinture",
  "couleur",
  "bleu",
  "rouge",
  "vert",
  "jaune",
  "rose",
  "blanc",
  "noir",
  "gris",
  "doudou",
  "chemise",
  "pantalon",
  "robe",
  "pull",
  "manteau",
  "bonnet",
  "echarpe",
  "gant",
  "chausson",
  "chaussure",
  "botte",
  "chapeau",
  "bouche",
  "nez",
  "oeil",
  "oreille",
  "main",
  "doigt",
  "bras",
  "jambe",
  "pied",
  "ventre",
  "tete",
  "grain",
  "sourire",
  "rire",
  "joie",
  "calin",
  "bisou",
  "souris",
  "maison",
  "ecureuil",
  "castor",
  "pirate",
  "magicien",
  "prince",
  "princesse",
  "dragon",
  "chateau",
  "moulin",
  "nuits",
  "brique",
  "crocodile",
  "oiseau",
  "ancre",
  "orchestre",
  "bonjour",
  "pirouette",
  "champion",
  "champ",
  "pont",
  "route",
  "village",
  "ville",
  "place",
  "parc",
  "ecole",
  "hopital",
  "marche",
  "boutique",
  "coin",
  "soir",
  "mouche",
  "sapin",
  "matin",
  "midi",
  "nuit",
  "lundi",
  "mardi",
  "mercredi",
  "jeudi",
  "vendredi",
  "samedi",
  "dimanche",
  "janvier",
  "fevrier",
  "mars",
  "avril",
  "mai",
  "juin",
  "juillet",
  "aout",
  "septembre",
  "octobre",
  "novembre",
  "decembre"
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
    const triple = lower.slice(i, i + 3);
    const pair = lower.slice(i, i + 2);

    if (TRIGRAMS.includes(triple) && isValidPolygramAt(lower, i, triple)) {
      tokens.push({
        text: word.slice(i, i + 3),
        kind: "digram",
        start: i,
        end: i + 3
      });
      i += 3;
      continue;
    }

    if (DIGRAMS.includes(pair) && isValidPolygramAt(lower, i, pair)) {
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

function isValidPolygramAt(lowerWord, start, polygram) {
  if (!CONTEXTUAL_NASAL_POLYGRAMS.has(polygram)) {
    return true;
  }

  const next = lowerWord[start + polygram.length];
  if (!next) {
    return true;
  }

  // For nasal values, a following vowel usually breaks the composed sound.
  if (vowels.has(next)) {
    return false;
  }

  if (polygram.endsWith("n") && ["m", "b", "p"].includes(next)) {
    return false;
  }

  if (polygram.endsWith("m") && !["m", "b", "p"].includes(next)) {
    return false;
  }

  return true;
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

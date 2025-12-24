/**
 * Content Moderation Service
 * Handles profanity filtering and content moderation for posts and comments
 */

// Profanity word list for filtering
const profanityWords = [
  // Common profanity
  'fuck', 'fucking', 'fucked', 'fucker', 'fucks', 'fuckin',
  'shit', 'shitting', 'shitty', 'bullshit',
  'ass', 'asshole', 'asses', 'dumbass', 'jackass', 'badass',
  'bitch', 'bitches', 'bitchy', 'bitching',
  'damn', 'dammit', 'goddamn', 'goddammit',
  'hell', 'hella',
  'crap', 'crappy',
  'dick', 'dicks', 'dickhead',
  'cock', 'cocks',
  'pussy', 'pussies',
  'cunt', 'cunts',
  'bastard', 'bastards',
  'whore', 'whores',
  'slut', 'sluts', 'slutty',
  'piss', 'pissed', 'pissing',
  // Slurs and hate speech
  'nigger', 'nigga', 'niggers', 'niggas',
  'faggot', 'faggots', 'fag', 'fags',
  'retard', 'retarded', 'retards',
  'kike', 'kikes',
  'spic', 'spics',
  'chink', 'chinks',
  'wetback', 'wetbacks',
  'tranny', 'trannies',
  // Other offensive terms
  'stfu', 'gtfo', 'wtf', 'wth',
  'moron', 'idiot', 'stupid',
  'loser', 'losers',
  'suck', 'sucks', 'sucked',
  'screw', 'screwed',
  'jerk', 'jerks',
];

// Leetspeak character substitutions
const leetSubstitutions = {
  '@': 'a',
  '4': 'a',
  '8': 'b',
  '3': 'e',
  '1': 'i',
  '!': 'i',
  '0': 'o',
  '5': 's',
  '$': 's',
  '7': 't',
  '+': 't',
};

/**
 * Normalize text for profanity checking (handle leetspeak, spacing tricks)
 * @param {string} text - Text to normalize
 * @returns {string} Normalized text
 */
const normalizeForProfanityCheck = (text) => {
  let normalized = text.toLowerCase();

  // Replace leetspeak characters
  Object.entries(leetSubstitutions).forEach(([leet, letter]) => {
    normalized = normalized.split(leet).join(letter);
  });

  // Remove spaces between single characters (catches "f u c k")
  normalized = normalized.replace(/\s+/g, '');

  // Remove common separator characters used to evade filters
  normalized = normalized.replace(/[._\-*]+/g, '');

  return normalized;
};

/**
 * Check if text contains profanity
 * @param {string} text - Text to check
 * @returns {boolean} True if profanity found
 */
const containsProfanity = (text) => {
  const normalizedText = normalizeForProfanityCheck(text);

  // Check for words in normalized text
  for (const word of profanityWords) {
    if (normalizedText.includes(word)) {
      return true;
    }
  }

  // Also check original text with word boundaries
  const lowerText = text.toLowerCase();
  for (const word of profanityWords) {
    const pattern = new RegExp(`\\b${word}\\b`, 'i');
    if (pattern.test(lowerText)) {
      return true;
    }
  }

  return false;
};

/**
 * Moderation result object
 */
class ModerationResult {
  constructor({ isAllowed, isFlagged, reason = null, categories = [] }) {
    this.isAllowed = isAllowed;
    this.isFlagged = isFlagged;
    this.reason = reason;
    this.flaggedCategories = categories;
  }

  static allowed() {
    return new ModerationResult({ isAllowed: true, isFlagged: false });
  }

  static flagged({ reason, categories = [] }) {
    return new ModerationResult({
      isAllowed: false,
      isFlagged: true,
      reason,
      categories,
    });
  }
}

/**
 * Moderate content for posts and comments
 * @param {string} content - Content to moderate
 * @param {string} type - Type of content ('post' or 'comment')
 * @returns {ModerationResult} Moderation result
 */
export const moderateContent = (content, type = 'post') => {
  if (!content || typeof content !== 'string') {
    return ModerationResult.flagged({
      reason: 'Content is required',
      categories: ['empty'],
    });
  }

  const trimmedContent = content.trim();

  // Check minimum length
  const minLength = type === 'comment' ? 1 : 3;
  if (trimmedContent.length < minLength) {
    return ModerationResult.flagged({
      reason: `${type === 'post' ? 'Post' : 'Comment'} is too short`,
      categories: ['too_short'],
    });
  }

  // Check for profanity
  if (containsProfanity(content)) {
    return ModerationResult.flagged({
      reason: 'Content contains language that violates community guidelines',
      categories: ['profanity'],
    });
  }

  // Check for excessive caps (shouting) - only for longer content
  if (trimmedContent.length > 10) {
    const capsCount = (trimmedContent.match(/[A-Z]/g) || []).length;
    const nonSpaceLength = trimmedContent.replace(/\s/g, '').length;
    const capsRatio = capsCount / nonSpaceLength;

    if (capsRatio > 0.7) {
      return ModerationResult.flagged({
        reason: 'Please avoid using excessive capital letters',
        categories: ['caps'],
      });
    }
  }

  // Check for repeated characters (spam)
  if (/(.)\1{5,}/.test(content)) {
    return ModerationResult.flagged({
      reason: 'Please avoid repeating characters excessively',
      categories: ['spam'],
    });
  }

  // Check for common spam patterns
  const spamPatterns = [
    /\b(buy|sell|discount|free money|click here|subscribe)\b/i,
    /https?:\/\/[^\s]+/i, // URLs - can be relaxed later
  ];

  for (const pattern of spamPatterns) {
    if (pattern.test(content)) {
      return ModerationResult.flagged({
        reason: 'Content contains spam-like patterns',
        categories: ['spam'],
      });
    }
  }

  // Content passes all checks
  return ModerationResult.allowed();
};

/**
 * Validate report data
 * @param {object} reportData - Report data to validate
 * @returns {{ valid: boolean, error?: string }} Validation result
 */
export const validateReport = (reportData) => {
  const validReasons = [
    'spam',
    'harassment',
    'hateSpeech',
    'violence',
    'inappropriate',
    'misinformation',
    'other',
  ];

  if (!reportData.reason || !validReasons.includes(reportData.reason)) {
    return { valid: false, error: 'Invalid report reason' };
  }

  return { valid: true };
};

export default {
  moderateContent,
  validateReport,
  ModerationResult,
};

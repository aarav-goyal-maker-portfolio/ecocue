import Joi from "joi";

// Password validation regex: min 8 chars, 1 uppercase, 1 lowercase, 1 number, 1 special char
const passwordRegex =
  /^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[!@#$%^&*])[A-Za-z\d!@#$%^&*]{8,}$/;

// Validation schemas
export const signupSchema = Joi.object({
  email: Joi.string()
    .email({ tlds: { allow: false } })
    .required()
    .messages({
      "string.email":
        "Please provide a valid email address (e.g., user@example.com)",
      "any.required": "Email is required",
    }),

  password: Joi.string().pattern(passwordRegex).required().messages({
    "string.pattern.base":
      "Password must be at least 8 characters with 1 uppercase, 1 lowercase, 1 number, and 1 special character (!@#$%^&*)",
    "any.required": "Password is required",
  }),

  name: Joi.string().min(3).max(20).required().messages({
    "string.min": "Display name must be at least 3 characters",
    "string.max": "Display name cannot exceed 20 characters",
    "any.required": "Display name is required",
  }),

  gender: Joi.string()
    .valid("Male", "Female", "Prefer not to say", "Other")
    .optional()
    .messages({
      "any.only":
        "Gender must be one of: Male, Female, Prefer not to say, Other",
    }),



  country: Joi.string().min(2).max(50).default("India").optional().messages({
    "string.min": "Country must be at least 2 characters",
    "string.max": "Country cannot exceed 50 characters",
  }),

  referredBy: Joi.string()
    .alphanum()
    .uppercase()
    .min(6)
    .max(15)
    .optional()
    .messages({
      "string.alphanum": "Referral code must contain only letters and numbers",
      "string.uppercase": "Referral code must be uppercase",
      "string.min": "Referral code must be at least 6 characters",
      "string.max": "Referral code cannot exceed 15 characters",
    }),

  role: Joi.string()
    .valid("user", "admin")
    .default("user")
    .optional()
    .messages({
      "any.only": "Role must be either 'user' or 'admin'",
    }),

  fcmToken: Joi.string().trim().min(20).max(4096).optional().messages({
    "string.min": "FCM token looks invalid",
    "string.max": "FCM token looks invalid",
  }),
});

export const loginSchema = Joi.object({
  email: Joi.string()
    .email({ tlds: { allow: false } })
    .required()
    .messages({
      "string.email": "Please provide a valid email address",
      "any.required": "Email is required",
    }),

  password: Joi.string().required().messages({
    "any.required": "Password is required",
  }),

  fcmToken: Joi.string().trim().min(20).max(4096).optional().messages({
    "string.min": "FCM token looks invalid",
    "string.max": "FCM token looks invalid",
  }),
});

export const profileSchema = Joi.object({
  name: Joi.string().min(3).max(50).required().messages({
    "string.min": "Name must be at least 3 characters",
    "string.max": "Name cannot exceed 50 characters",
    "any.required": "Name is required",
  }),

  gender: Joi.string()
    .valid("Male", "Female", "Prefer not to say", "Other")
    .required()
    .messages({
      "any.only":
        "Gender must be one of: Male, Female, Prefer not to say, Other",
      "any.required": "Gender is required",
    }),


  country: Joi.string()
    .min(2)
    .max(50)
    .optional()
    .default("India")
    .messages({
      "string.min": "Country must be at least 2 characters",
      "string.max": "Country cannot exceed 50 characters",
    }),

  referredBy: Joi.string()
    .alphanum()
    .min(8)
    .max(20)
    .optional()
    .messages({
      "string.alphanum": "Referral code must contain only letters and numbers",
      "string.min": "Referral code must be at least 8 characters",
      "string.max": "Referral code cannot exceed 20 characters",
    }),
});

export const passwordResetSchema = Joi.object({
  email: Joi.string()
    .email({ tlds: { allow: false } })
    .required()
    .messages({
      "string.email": "Please provide a valid email address",
      "any.required": "Email is required",
    }),
});

export const socialLoginSchema = Joi.object({
  idToken: Joi.string().required().messages({
    "any.required": "ID token is required",
  }),
  photoUrl: Joi.string().uri().optional().allow(null, '').messages({
    "string.uri": "Photo URL must be a valid URL",
  }),
  displayName: Joi.string().max(100).optional().allow(null, '').messages({
    "string.max": "Display name cannot exceed 100 characters",
  }),
  timezone: Joi.string().max(50).optional().messages({
    "string.max": "Timezone cannot exceed 50 characters",
  }),
  fcmToken: Joi.string().trim().min(20).max(4096).optional().messages({
    "string.min": "FCM token looks invalid",
    "string.max": "FCM token looks invalid",
  }),
});

// Validation middleware
export const validateRequest = (schema) => {
  return (req, res, next) => {
    const { error } = schema.validate(req.body, { abortEarly: false });

    if (error) {
      const errors = error.details.map((detail) => ({
        field: detail.path[0],
        message: detail.message,
      }));

      return res.status(400).json({
        success: false,
        message: "Validation failed",
        errors,
      });
    }

    next();
  };
};

export const goalSchema = Joi.object({
  dailyTargetKg: Joi.number().min(0.5).max(200).allow(null).required().messages({
    "number.min": "Goal must be at least 0.5 kg per day",
    "number.max": "Goal cannot exceed 200 kg per day",
    "any.required": "dailyTargetKg is required (null clears the goal)",
  }),
});

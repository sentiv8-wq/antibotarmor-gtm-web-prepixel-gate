___TERMS_OF_SERVICE___

By creating or modifying this file you agree to Google Tag Manager's Community
Template Gallery Developer Terms of Service available at
https://developers.google.com/tag-manager/gallery-tos (or such other URL as
Google may provide), as modified from time to time.


___INFO___

{
  "type": "MACRO",
  "id": "cvt_temp_public_id",
  "version": 1,
  "securityGroups": [],
  "displayName": "Antibot Armor Pro — Pre-Pixel Edge & Consent Gate",
  "categories": [
    "ANALYTICS",
    "UTILITY"
  ],
  "description": "Pre-pixel bot & CIPA/TCPA/GDPR gate variable. Reads self-hosted Antibot Armor Pro edge verification cookies/dataLayer signals and Consent Mode v2 before firing ad tags.",
  "containerContexts": [
    "WEB"
  ]
}


___TEMPLATE_PARAMETERS___

[
  {
    "type": "SELECT",
    "name": "outputMode",
    "displayName": "Variable Output Format",
    "macrosInSelect": false,
    "selectItems": [
      {
        "value": "boolean_allow",
        "displayValue": "Boolean (true = allow ad pixels, false = block)"
      },
      {
        "value": "status_label",
        "displayValue": "Status String (verified_human / unverified_or_bot / consent_blocked)"
      },
      {
        "value": "dedup_event_id",
        "displayValue": "Edge Event ID (ab_<ULID> for Meta CAPI / Google Ads dedup)"
      }
    ],
    "simpleValueType": true,
    "defaultValue": "boolean_allow",
    "help": "Use Boolean mode in Trigger conditions (equals true) or Blocking Triggers (equals false) to stop ad pixels from firing on unverified bot traffic."
  },
  {
    "type": "TEXT",
    "name": "edgeCookieName",
    "displayName": "Edge Verification Cookie Name",
    "simpleValueType": true,
    "defaultValue": "ab_armor_verified",
    "help": "First-party cookie set by your self-hosted Antibot Armor Pro Nginx/Linux edge layer after TCP/TLS & session validation."
  },
  {
    "type": "TEXT",
    "name": "dataLayerStatusKey",
    "displayName": "Data Layer Status Key",
    "simpleValueType": true,
    "defaultValue": "antibot_armor_status",
    "help": "Optional dataLayer variable populated by your server template (expected values: 'verified', 'human', 'pass', '1', or 'true')."
  },
  {
    "type": "TEXT",
    "name": "eventIdCookieName",
    "displayName": "Deduplication Event ID Cookie / Data Layer Key",
    "simpleValueType": true,
    "defaultValue": "ab_armor_eid",
    "help": "Used when Output Format is set to Edge Event ID for browser-to-sGTM / Meta CAPI v21 deduplication."
  },
  {
    "type": "SELECT",
    "name": "enforcementPolicy",
    "displayName": "Fallback Policy When Edge Signal Is Absent",
    "macrosInSelect": false,
    "selectItems": [
      {
        "value": "strict_pre_pixel",
        "displayValue": "Strict Pre-Pixel Gate (block tags until edge signal is verified)"
      },
      {
        "value": "shadow_audit",
        "displayValue": "Shadow Pilot Mode (allow unless explicit bot/quarantine flag is present)"
      }
    ],
    "simpleValueType": true,
    "defaultValue": "strict_pre_pixel"
  },
  {
    "type": "CHECKBOX",
    "name": "requireAdStorageConsent",
    "checkboxText": "Also Require Consent Mode v2 'ad_storage' Granted (CIPA § 631 / GDPR / PECR)",
    "simpleValueType": true,
    "defaultValue": false,
    "help": "When enabled, returns false / 'consent_blocked' until Google Consent Mode 'ad_storage' is explicitly granted."
  },
  {
    "type": "CHECKBOX",
    "name": "debugLogging",
    "checkboxText": "Log Gate Decisions in GTM Preview Console",
    "simpleValueType": true,
    "defaultValue": false
  }
]


___SANDBOXED_JS_FOR_WEB_TEMPLATE___

const getCookieValues = require('getCookieValues');
const copyFromDataLayer = require('copyFromDataLayer');
const isConsentGranted = require('isConsentGranted');
const logToConsole = require('logToConsole');
const makeString = require('makeString');

const outputMode = data.outputMode || 'boolean_allow';
const cookieName = data.edgeCookieName || 'ab_armor_verified';
const dlKey = data.dataLayerStatusKey || 'antibot_armor_status';
const eidKey = data.eventIdCookieName || 'ab_armor_eid';
const policy = data.enforcementPolicy || 'strict_pre_pixel';

// 1. Handle Deduplication Event ID output mode
if (outputMode === 'dedup_event_id') {
  const dlEid = copyFromDataLayer(eidKey, 2);
  if (dlEid) {
    return makeString(dlEid);
  }
  const cookieEids = getCookieValues(eidKey);
  if (cookieEids && cookieEids.length > 0 && cookieEids[0]) {
    return makeString(cookieEids[0]);
  }
  return '';
}

// 2. Optional Consent Mode v2 Gate (CIPA / GDPR / PECR pre-consent hardening)
if (data.requireAdStorageConsent === true) {
  if (!isConsentGranted('ad_storage')) {
    if (data.debugLogging) {
      logToConsole('[Antibot Armor Pro] Blocked pre-pixel execution: ad_storage consent not granted.');
    }
    return outputMode === 'boolean_allow' ? false : 'consent_blocked';
  }
}

// 3. Evaluate Self-Hosted Edge Cookie & Data Layer Signals
let cookies = getCookieValues(cookieName);
if (!cookies || cookies.length === 0) { cookies = getCookieValues('__Host-ab_sec'); }
if (!cookies || cookies.length === 0) { cookies = getCookieValues('_ab_human_tok'); }
const rawCookie = (cookies && cookies.length > 0 && cookies[0]) ? makeString(cookies[0]).toLowerCase().trim() : '';
const rawDlVal = copyFromDataLayer(dlKey, 2);
const dlStatus = rawDlVal !== undefined && rawDlVal !== null ? makeString(rawDlVal).toLowerCase().trim() : '';

function isExplicitPass(val) {
  if (!val) return false;
  return (
    val === '1' ||
    val === 'true' ||
    val === 'verified' ||
    val === 'verified_human' ||
    val === 'human' ||
    val === 'pass' ||
    val === 'allow' ||
    val.indexOf('ok_') === 0 ||
    val.indexOf('ab_ok') === 0
  );
}

function isExplicitBlock(val) {
  if (!val) return false;
  return (
    val === '0' ||
    val === 'false' ||
    val === 'bot' ||
    val === 'block' ||
    val === 'blocked' ||
    val === 'quarantine' ||
    val === 'suspect' ||
    val === 'datacenter'
  );
}

const explicitlyBlocked = isExplicitBlock(rawCookie) || isExplicitBlock(dlStatus);
const explicitlyVerified = !explicitlyBlocked && (isExplicitPass(rawCookie) || isExplicitPass(dlStatus));

let allowExecution = false;
if (explicitlyBlocked) {
  allowExecution = false;
} else if (explicitlyVerified) {
  allowExecution = true;
} else if (policy === 'shadow_audit') {
  allowExecution = true;
} else {
  allowExecution = false;
}

if (data.debugLogging) {
  logToConsole(
    '[Antibot Armor Pro] cookie=' + rawCookie +
    ' dl=' + dlStatus +
    ' policy=' + policy +
    ' allow=' + allowExecution
  );
}

if (outputMode === 'boolean_allow') {
  return allowExecution;
}
return allowExecution ? 'verified_human' : 'unverified_or_bot';


___WEB_PERMISSIONS___

[
  {
    "instance": {
      "key": {
        "publicId": "get_cookies",
        "versionId": "1"
      },
      "param": [
        {
          "key": "cookieAccess",
          "value": {
            "type": 1,
            "string": "specific"
          }
        },
        {
          "key": "cookieNames",
          "value": {
            "type": 2,
            "listItem": [
              {
                "type": 1,
                "string": "ab_armor_verified"
              },
              {
                "type": 1,
                "string": "ab_armor_eid"
              },
              {
                "type": 1,
                "string": "_ab_human_tok"
              },
              {
                "type": 1,
                "string": "__Host-ab_sec"
              }
            ]
          }
        }
      ]
    },
    "clientAnnotations": {
      "isEditedByUser": true
    },
    "isRequired": true
  },
  {
    "instance": {
      "key": {
        "publicId": "read_data_layer",
        "versionId": "1"
      },
      "param": [
        {
          "key": "allowedKeys",
          "value": {
            "type": 1,
            "string": "specific"
          }
        },
        {
          "key": "keyPatterns",
          "value": {
            "type": 2,
            "listItem": [
              {
                "type": 1,
                "string": "antibot_armor_status"
              },
              {
                "type": 1,
                "string": "ab_armor_eid"
              }
            ]
          }
        }
      ]
    },
    "clientAnnotations": {
      "isEditedByUser": true
    },
    "isRequired": true
  },
  {
    "instance": {
      "key": {
        "publicId": "access_consent",
        "versionId": "1"
      },
      "param": [
        {
          "key": "consentTypes",
          "value": {
            "type": 2,
            "listItem": [
              {
                "type": 3,
                "mapKey": [
                  {
                    "type": 1,
                    "string": "consentType"
                  },
                  {
                    "type": 1,
                    "string": "read"
                  },
                  {
                    "type": 1,
                    "string": "write"
                  }
                ],
                "mapValue": [
                  {
                    "type": 1,
                    "string": "ad_storage"
                  },
                  {
                    "type": 8,
                    "boolean": true
                  },
                  {
                    "type": 8,
                    "boolean": false
                  }
                ]
              }
            ]
          }
        }
      ]
    },
    "clientAnnotations": {
      "isEditedByUser": true
    },
    "isRequired": true
  },
  {
    "instance": {
      "key": {
        "publicId": "logging",
        "versionId": "1"
      },
      "param": [
        {
          "key": "environments",
          "value": {
            "type": 1,
            "string": "debug"
          }
        }
      ]
    },
    "isRequired": true
  }
]


___TESTS___

scenarios:
- name: Allows ad tags when ab_armor_verified cookie is verified
  code: |-
    const mockData = {
      outputMode: 'boolean_allow',
      edgeCookieName: 'ab_armor_verified',
      enforcementPolicy: 'strict_pre_pixel',
      requireAdStorageConsent: false
    };
    mock('getCookieValues', function(name) {
      return name === 'ab_armor_verified' ? ['verified'] : [];
    });
    mock('copyFromDataLayer', function() { return undefined; });
    let variableResult = runCode(mockData);
    assertThat(variableResult).isEqualTo(true);
- name: Blocks ad tags in strict mode when edge signal is missing
  code: |-
    const mockData = {
      outputMode: 'boolean_allow',
      edgeCookieName: 'ab_armor_verified',
      enforcementPolicy: 'strict_pre_pixel',
      requireAdStorageConsent: false
    };
    mock('getCookieValues', function() { return []; });
    mock('copyFromDataLayer', function() { return undefined; });
    let variableResult = runCode(mockData);
    assertThat(variableResult).isEqualTo(false);
- name: Blocks ad tags when explicit bot flag is set even in shadow mode
  code: |-
    const mockData = {
      outputMode: 'status_label',
      edgeCookieName: 'ab_armor_verified',
      enforcementPolicy: 'shadow_audit',
      requireAdStorageConsent: false
    };
    mock('getCookieValues', function() { return ['bot']; });
    mock('copyFromDataLayer', function() { return undefined; });
    let variableResult = runCode(mockData);
    assertThat(variableResult).isEqualTo('unverified_or_bot');


___NOTES___

Antibot Armor Pro Global (https://antibotarmor.com)
Apache 2.0 Open-Source Web GTM Pre-Pixel Edge & Consent Gate Variable.
Zero third-party network calls from browser; evaluates first-party self-hosted edge telemetry.

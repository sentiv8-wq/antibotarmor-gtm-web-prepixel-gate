# Antibot Armor Pro — Web GTM Pre-Pixel Edge & Consent Gate Variable

Official Apache-2.0 **Google Tag Manager (Web)** Variable Template for **[Antibot Armor Pro — Global Edition](https://antibotarmor.com)**.

- Evaluates self-hosted first-party edge cookies (`ab_armor_verified`, `__Host-ab_sec`, `_ab_human_tok`), `dataLayer` status keys, and optional Google Consent Mode v2 (`ad_storage`) **before** Google Ads, Meta Pixel, TikTok, or LinkedIn tags fire.
- Extracts deterministic `ab_<ULID>` deduplication event IDs for browser-to-sGTM / Meta CAPI v21 matching.
- Zero external third-party browser requests; 3 built-in unit tests in `___TESTS___`.
- Docs & Free 15-Second Funnel X-Ray: https://antibotarmor.com/docs.html

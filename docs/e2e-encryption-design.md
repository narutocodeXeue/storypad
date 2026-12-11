# End-to-End Encryption Design

Status: proposal — implementation has not started.

## Goal

When encrypted backup mode is enabled, cloud storage providers (including Google Drive) receive backup data they cannot read. Encryption and decryption happen on the user's device. The user uses a separate encryption password; it is never uploaded or sent to a cloud provider.

## Current backup flow

StoryPad currently serializes backup data as JSON. The sync checker downloads and parses that JSON, while the uploader serializes and uploads it. The sync pipeline also handles media/assets separately from the yearly backup JSON. Encryption must therefore cover both the backup payload and any separately uploaded private media before the feature can honestly claim that all backed-up note content is protected.

## Security design

- Use a maintained, audited cryptography package; do not implement cryptographic primitives.
- Use authenticated encryption (AES-256-GCM or another well-supported AEAD supported by the chosen Dart package).
- Derive the encryption key from the separate password with a password-based KDF. Prefer Argon2id if the selected maintained package supports all target platforms reliably; otherwise select a reviewed PBKDF2-HMAC-SHA-256 configuration and document its parameters.
- Generate a fresh cryptographically secure random salt for each backup key derivation and a fresh nonce for every encryption operation.
- Store only the format version, KDF identifier and parameters, salt, nonce, and ciphertext in the cloud backup envelope. Never store the password or derived key.
- Verify the authentication tag before parsing or importing decrypted content. A wrong password or modified file must fail closed, with no partial database import.
- Keep passwords and derived keys in memory only for the operation/session that needs them. Do not log them or include them in crash reports.

## Compatibility and migration

- Preserve the existing plaintext backup reader so existing backups remain restorable.
- Make encrypted backups a distinct, versioned format that can be detected before JSON parsing.
- Do not silently replace the only existing readable backup with an encrypted backup.
- Do not automatically upload plaintext after encryption is enabled.
- Define explicit behavior for mixed devices and providers before enabling encrypted sync. Older app versions cannot read encrypted backups.
- A lost encryption password means the encrypted backup cannot be recovered. The app must explain this clearly and must never imply that Google can reset it.

## Implementation sequence

1. Map all backup payload and media upload/download paths, plus the existing backup format/version rules.
2. Add a small, isolated encryption module with a versioned envelope and focused unit tests (round-trip, wrong password, tampering, malformed envelope, and fresh salt/nonce).
3. Add password setup/unlock UI and safe in-memory key handling; never ask users to share passwords outside the app.
4. Integrate encryption at the serialization boundary so every cloud provider uses the same encrypted representation.
5. Encrypt separately uploaded media/assets too, or clearly scope and disclose any exclusions before calling the feature end-to-end.
6. Add compatibility/migration safeguards and sync tests, then run the existing Flutter test and CI suites.

## Not in scope yet

- App release or store publishing.
- A server-side password recovery mechanism.
- Changing the existing local database encryption model.

## Safety checks before merging

- No password, plaintext note payload, or derived key is sent to cloud APIs.
- No plaintext private media is uploaded while encrypted mode is enabled.
- Decryption/authentication completes before any import writes occur.
- Existing plaintext backups remain readable.
- Tests cover corrupt data, wrong passwords, interrupted sync, and old/new format interoperability.

"""Envelope encryption: KMS protects a data key, and the data key encrypts the file locally."""

import os

import boto3
from cryptography.exceptions import InvalidTag
from cryptography.hazmat.primitives.ciphers.aead import AESGCM

kms = boto3.client("kms")
key_id = kms.create_key(Description="LeLe Shop envelope example")["KeyMetadata"]["KeyId"]
context = {"file": "catalog.csv"}
catalog = b"sku,price\n" + b"p01,10.00\n" * 100_000  # about 1 MB: too big for kms.encrypt

# 1. Ask KMS for a data key: once in plain text, once encrypted with the KMS key.
data_key = kms.generate_data_key(KeyId=key_id, KeySpec="AES_256", EncryptionContext=context)

# 2. Encrypt the data locally. AES-GCM needs a new random nonce for every message.
nonce = os.urandom(12)
ciphertext = AESGCM(data_key["Plaintext"]).encrypt(nonce, catalog, None)

# 3. Store the ciphertext, the nonce, and the ENCRYPTED data key. Forget the plain one.
stored = {"key": data_key["CiphertextBlob"], "nonce": nonce, "data": ciphertext}
del data_key
print(f"stored {len(stored['data']):,} bytes of data and {len(stored['key'])} bytes of encrypted key")

# 4. To read it back, KMS decrypts the small data key, and the file is decrypted locally.
plain_key = kms.decrypt(CiphertextBlob=stored["key"], EncryptionContext=context)["Plaintext"]
restored = AESGCM(plain_key).decrypt(stored["nonce"], stored["data"], None)
print("restored:", restored == catalog)

# AES-GCM also detects changes: one flipped bit and decryption fails.
tampered = bytes([stored["data"][0] ^ 1]) + stored["data"][1:]
try:
    AESGCM(plain_key).decrypt(stored["nonce"], tampered, None)
except InvalidTag:
    print("tampered data rejected")

kms.schedule_key_deletion(KeyId=key_id, PendingWindowInDays=7)

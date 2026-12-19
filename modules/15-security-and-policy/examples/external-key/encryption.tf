terraform {
  encryption {
    # 1. An external program supplies the key material (protocol v1).
    key_provider "external" "kms_cli" {
      command = ["./key-program.sh"]
    }

    # 2. pbkdf2 takes that output as its passphrase (chain, 1.10+).
    key_provider "pbkdf2" "stretched" {
      chain = key_provider.external.kms_cli
    }

    method "aes_gcm" "main" {
      keys = key_provider.pbkdf2.stretched
    }

    state {
      method   = method.aes_gcm.main
      enforced = true
    }

    plan {
      method   = method.aes_gcm.main
      enforced = true
    }
  }
}

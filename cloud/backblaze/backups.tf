resource "b2_bucket" "backups" {
  bucket_name = "backups-km"
  bucket_type = "allPrivate"

  file_lock_configuration {
    is_file_lock_enabled = false
  }

  default_server_side_encryption {
    mode      = "SSE-B2"
    algorithm = "AES256"
  }

  lifecycle_rules {
    file_name_prefix             = ""
    days_from_hiding_to_deleting = 7
  }
}

resource "b2_application_key" "backups_key" {
  key_name   = "backups-key"
  bucket_ids = [b2_bucket.backups.id]
  capabilities = [
    "deleteFiles",
    "listAllBucketNames",
    "listBuckets",
    "listFiles",
    "readBucketEncryption",
    "readBuckets",
    "readFiles",
    "shareFiles",
    "writeBucketEncryption",
    "writeFiles",
  ]
}

output "backups_key" {
  value     = b2_application_key.backups_key.application_key
  sensitive = true
}

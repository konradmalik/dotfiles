resource "b2_bucket" "state" {
  bucket_name = "terraform-state-km"
  bucket_type = "allPrivate"

  default_server_side_encryption {
    mode      = "SSE-B2"
    algorithm = "AES256"
  }

  lifecycle_rules {
    file_name_prefix             = ""
    days_from_hiding_to_deleting = 90
  }

  lifecycle {
    prevent_destroy = true
  }
}

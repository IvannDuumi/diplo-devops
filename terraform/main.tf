terraform {
  required_version = ">= 1.6"
  required_providers {
    harbor = {
      source  = "goharbor/harbor"
      version = "~> 3.10"
    }
  }
}

provider "harbor" {
  url      = var.harbor_url
  username = "admin"
  password = var.harbor_admin_password
}

# Proyecto privado: solo se pueden descargar imágenes firmadas con cosign.
resource "harbor_project" "mistock" {
  name                        = "mistock"
  public                      = false
  vulnerability_scanning      = true
  enable_content_trust_cosign = true
  force_destroy               = true # permite borrar todo con "terraform destroy"
}

# Cuenta del pipeline: solo puede leer y publicar en este proyecto.
resource "harbor_robot_account" "ci" {
  name        = "ci"
  description = "Usada por GitHub Actions"
  level       = "project"
  duration    = 90

  permissions {
    kind      = "project"
    namespace = harbor_project.mistock.name

    access {
      resource = "repository"
      action   = "pull"
    }
    access {
      resource = "repository"
      action   = "push"
    }
  }
}

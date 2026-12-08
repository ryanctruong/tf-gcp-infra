# Preserve the identity of resources moved from the root into application modules.

moved {
  from = google_artifact_registry_repository_iam_member.ghostbuster_deployer_artifactregistry_writer_ghostbuster_images
  to   = module.ghostbuster.google_artifact_registry_repository_iam_member.ghostbuster_deployer_artifactregistry_writer_ghostbuster_images
}

moved {
  from = google_artifact_registry_repository_iam_member.github_deploy_artifactregistry_writer_pweb_images
  to   = module.personal_website.google_artifact_registry_repository_iam_member.github_deploy_artifactregistry_writer_pweb_images
}

moved {
  from = google_cloud_run_v2_service.ghostbuster
  to   = module.ghostbuster.google_cloud_run_v2_service.ghostbuster
}

moved {
  from = google_cloud_run_v2_service.personal_website
  to   = module.personal_website.google_cloud_run_v2_service.personal_website
}

moved {
  from = google_cloud_run_v2_service.personal_website_api
  to   = module.personal_website.google_cloud_run_v2_service.personal_website_api
}

moved {
  from = google_cloud_run_v2_service_iam_member.ghostbuster_push_run_invoker_ghostbuster
  to   = module.ghostbuster.google_cloud_run_v2_service_iam_member.ghostbuster_push_run_invoker_ghostbuster
}

moved {
  from = google_cloud_run_v2_service_iam_member.scheduler_invoker
  to   = module.ghostbuster.google_cloud_run_v2_service_iam_member.scheduler_invoker
}

moved {
  from = google_cloud_run_v2_service_iam_member.website_runtime_run_invoker_personal_website_api
  to   = module.personal_website.google_cloud_run_v2_service_iam_member.website_runtime_run_invoker_personal_website_api
}

moved {
  from = google_project_iam_member.ghostbuster_deployer_run_developer_project
  to   = module.ghostbuster.google_project_iam_member.ghostbuster_deployer_run_developer_project
}

moved {
  from = google_project_iam_member.ghostbuster_runtime_aiplatform_user_project
  to   = module.ghostbuster.google_project_iam_member.ghostbuster_runtime_aiplatform_user_project
}

moved {
  from = google_project_iam_member.github_deploy_run_developer_project
  to   = module.personal_website.google_project_iam_member.github_deploy_run_developer_project
}

moved {
  from = google_pubsub_subscription.ghostbuster_gmail_local
  to   = module.ghostbuster.google_pubsub_subscription.ghostbuster_gmail_local
}

moved {
  from = google_pubsub_subscription.ghostbuster_gmail_push
  to   = module.ghostbuster.google_pubsub_subscription.ghostbuster_gmail_push
}

moved {
  from = google_pubsub_topic.ghostbuster_gmail
  to   = module.ghostbuster.google_pubsub_topic.ghostbuster_gmail
}

moved {
  from = google_secret_manager_secret_iam_member.api_runtime_secretmanager_secret_accessor_neon_database_url
  to   = module.personal_website.google_secret_manager_secret_iam_member.api_runtime_secretmanager_secret_accessor_neon_database_url
}

moved {
  from = google_secret_manager_secret_iam_member.ghostbuster_runtime_secretmanager_secret_accessor_ghostbuster_google_user_credentials
  to   = module.ghostbuster.google_secret_manager_secret_iam_member.ghostbuster_runtime_secretmanager_secret_accessor_ghostbuster_google_user_credentials
}

moved {
  from = google_secret_manager_secret_iam_member.ghostbuster_runtime_secretmanager_secret_accessor_neon_database_url
  to   = module.ghostbuster.google_secret_manager_secret_iam_member.ghostbuster_runtime_secretmanager_secret_accessor_neon_database_url
}

moved {
  from = google_service_account.api_runtime
  to   = module.personal_website.google_service_account.api_runtime
}

moved {
  from = google_service_account.ghostbuster_deployer
  to   = module.ghostbuster.google_service_account.ghostbuster_deployer
}

moved {
  from = google_service_account.ghostbuster_push
  to   = module.ghostbuster.google_service_account.ghostbuster_push
}

moved {
  from = google_service_account.ghostbuster_runtime
  to   = module.ghostbuster.google_service_account.ghostbuster_runtime
}

moved {
  from = google_service_account.ghostbuster_scheduler
  to   = module.ghostbuster.google_service_account.ghostbuster_scheduler
}

moved {
  from = google_service_account.github_deploy
  to   = module.personal_website.google_service_account.github_deploy
}

moved {
  from = google_service_account.website_runtime
  to   = module.personal_website.google_service_account.website_runtime
}

moved {
  from = google_service_account_iam_member.ghostbuster_deployer_iam_service_account_user_ghostbuster_runtime
  to   = module.ghostbuster.google_service_account_iam_member.ghostbuster_deployer_iam_service_account_user_ghostbuster_runtime
}

moved {
  from = google_service_account_iam_member.github_actions_iam_workload_identity_user_ghostbuster_deployer
  to   = module.ghostbuster.google_service_account_iam_member.github_actions_iam_workload_identity_user_ghostbuster_deployer
}

moved {
  from = google_service_account_iam_member.github_actions_iam_workload_identity_user_github_deploy
  to   = module.personal_website.google_service_account_iam_member.github_actions_iam_workload_identity_user_github_deploy
}

moved {
  from = google_service_account_iam_member.github_deploy_iam_service_account_user_api_runtime
  to   = module.personal_website.google_service_account_iam_member.github_deploy_iam_service_account_user_api_runtime
}

moved {
  from = google_service_account_iam_member.github_deploy_iam_service_account_user_website_runtime
  to   = module.personal_website.google_service_account_iam_member.github_deploy_iam_service_account_user_website_runtime
}

moved {
  from = google_storage_bucket_iam_member.api_runtime_storage_object_viewer_rt_pweb_prod_geoip
  to   = module.personal_website.google_storage_bucket_iam_member.api_runtime_storage_object_viewer_rt_pweb_prod_geoip
}

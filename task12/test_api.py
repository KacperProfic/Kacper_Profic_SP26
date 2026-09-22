import allure

@allure.title("Verify that 10 posts were created for user 3")
@allure.description("Loads test data for user with Id=3 and verifies exactly 10 posts exist.")
def test_user_with_posts(provide_posts_data):
    posts = provide_posts_data
    
    assert len(posts) == 10, f"Expected 10 posts for user 3, but found {len(posts)}"


@allure.title("Verify data is presented in GCP and AWS")
@allure.description("Checks that both GCP and AWS buckets for the specific date are not empty.")
def test_data_is_presented_between_staging_raw(list_gcs_blobs, list_aws_blobs):
    gcp_objects_count = len(list_gcs_blobs)
    aws_objects_count = len(list_aws_blobs)
    
    assert gcp_objects_count > 0, "GCP bucket is empty for the specified date prefix"
    assert aws_objects_count > 0, "AWS bucket is empty for the specified date prefix"
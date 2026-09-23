import allure
import time
from selenium.webdriver.common.by import By
from selenium.webdriver.common.keys import Keys
from selenium.webdriver.support.ui import WebDriverWait
from selenium.webdriver.support import expected_conditions as EC
from selenium.webdriver.support.relative_locator import locate_with
from selenium.common.exceptions import TimeoutException


@allure.title("Verify that 10 posts were created for user 3")
@allure.description("Loads test data for user with Id 3 and verifies exactly 10 posts exist.")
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


@allure.title("Google Search Flow")
def test_google_search_flow(browser):
    browser.implicitly_wait(10)
    browser.get("https://www.google.com")

    try:
        cookie_button = WebDriverWait(browser, 5).until(
            EC.element_to_be_clickable((By.ID, "L2AGLb"))
        )
        cookie_button.click()
    except TimeoutException:
        print("No cookie pop-up found")

    search_box = browser.find_element(By.NAME, "q")
    search_box.send_keys("Selenium")
    search_box.send_keys(Keys.RETURN)

    wait = WebDriverWait(browser, 60)
    first_result = wait.until(
        EC.element_to_be_clickable((By.CSS_SELECTOR, "div#search h3"))
    )
    assert first_result.is_displayed(), "First result is not displayed"
    first_result.click()

@allure.title("Verify Locators Strategy")
def test_locators_task(browser):
    browser.implicitly_wait(10)

    
    browser.get("https://phptravels.com/demo/")
    time.sleep(2)

    elem_class_1 = browser.find_element(By.CLASS_NAME, "first_name")
    elem_class_2 = browser.find_element(By.CLASS_NAME, "last_name")
    elem_css_1 = browser.find_element(By.CSS_SELECTOR, "#number")
    elem_xpath_1 = browser.find_element(By.XPATH, "//button[@id='demo']")
    elem_rel_1 = browser.find_element(locate_with(By.TAG_NAME, "input").below(elem_class_2))

    assert elem_class_1.is_displayed()
    assert elem_xpath_1.is_displayed()

    browser.get("https://phptravels.org/register.php")
    time.sleep(2)

    elem_id_1 = browser.find_element(By.ID, "inputFirstName")
    elem_name_1 = browser.find_element(By.NAME, "email")
    elem_css_2 = browser.find_element(By.CSS_SELECTOR, "input#inputPhone")
    elem_xpath_2 = browser.find_element(By.XPATH, "//input[@id='inputAddress1']")
    
    assert elem_id_1.is_displayed()
    assert elem_name_1.is_displayed()
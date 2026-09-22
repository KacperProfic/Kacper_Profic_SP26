from selenium import webdriver
from selenium.webdriver.common.by import By
from selenium.webdriver.support.relative_locator import locate_with
import time

def run_locators_task():
    print("Starting search")
    driver = webdriver.Chrome()
    driver.implicitly_wait(10)

    try:
        print("\nNavigating to - https://phptravels.com/demo/")
        driver.get("https://phptravels.com/demo/")
        time.sleep(2)

        elem_class_1 = driver.find_element(By.CLASS_NAME, "first_name")
        print("CLASS_NAME 1 - Found 'First Name'")

        elem_class_2 = driver.find_element(By.CLASS_NAME, "last_name")
        print("CLASS_NAME 2 - Found 'Last Name'")

        elem_css_1 = driver.find_element(By.CSS_SELECTOR, "#number")
        print("CSS_SELECTOR 1 - Found 'Result ?'")

        elem_xpath_1 = driver.find_element(By.XPATH, "//button[@id='demo']")
        print("XPATH 1 - Found 'SUBMIT' button")

        elem_rel_1 = driver.find_element(
            locate_with(By.TAG_NAME, "input").below(elem_class_2)
        )
        print("RELATIVE 1 - Found 'Email'")

        print("\nNavigating to https://phptravels.org/register.php")
        driver.get("https://phptravels.org/register.php")
        time.sleep(2)

        elem_id_1 = driver.find_element(By.ID, "inputFirstName")
        print("ID 1 -Found 'First Name'")

        elem_id_2 = driver.find_element(By.ID, "inputLastName")
        print("ID 2 - Found 'Last Name'")

        elem_name_1 = driver.find_element(By.NAME, "email")
        print("NAME 1 - Found 'Email Address'")

        elem_name_2 = driver.find_element(By.NAME, "companyname")
        print("NAME 2 - Found 'Company Name'")

        elem_css_2 = driver.find_element(By.CSS_SELECTOR, "input#inputPhone")
        print("CSS_SELECTOR 2 -Found 'Phone Number'")

        elem_xpath_2 = driver.find_element(By.XPATH, "//input[@id='inputAddress1']")
        print("XPATH 2 -Found 'Street Address'")

        base_elem_2 = driver.find_element(By.ID, "inputFirstName")
        elem_rel_2 = driver.find_element(
            locate_with(By.TAG_NAME, "input").to_right_of(base_elem_2)
        )
        print("RELATIVE 2 - Found 'Last Name'")

        print("\n All 12 elements located successfully")

    finally:
        driver.quit()

if __name__ == "__main__":
    run_locators_task()
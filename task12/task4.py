from selenium import webdriver
from selenium.webdriver.common.by import By
from selenium.webdriver.common.keys import Keys
from selenium.webdriver.support.ui import WebDriverWait
from selenium.webdriver.support import expected_conditions as EC

def run_google_search():
    print("Script starts")
    driver = webdriver.Chrome()
    driver.implicitly_wait(10)

    try:
        print("Opening google.com")
        driver.get("https://www.google.com")

        try:
            cookie_button = WebDriverWait(driver, 5).until(
                EC.element_to_be_clickable((By.ID, "L2AGLb"))
            )
            cookie_button.click()
            print("Acceptation of cookie pop-up")
        except:
            print("No cookie pop-up found")

        print("Searching for 'Selenium'")
        search_box = driver.find_element(By.NAME, "q")
        search_box.send_keys("Selenium")
        search_box.send_keys(Keys.RETURN)

        print("Waiting for results...")
        wait = WebDriverWait(driver, 60)
        
        first_result = wait.until(
            EC.element_to_be_clickable((By.CSS_SELECTOR, "div#search h3"))
        )
        print(f"Clicking link: {first_result.text}")
        first_result.click()

        print("\nPage has loaded")
        
    finally:
        input("\nPress ENTER to close the browser")
        driver.quit()

if __name__ == "__main__":
    run_google_search()
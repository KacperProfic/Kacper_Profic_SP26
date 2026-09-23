import time
from selenium.webdriver.support.ui import WebDriverWait as WDW
from selenium.webdriver.support import expected_conditions as EC
from selenium.webdriver.common.by import By

class PowerBiPlaygroundPage:
    def __init__(self, driver):
        self.driver = driver
        self.delay = driver.delay
        
        self.capture_report_views_card = (By.XPATH, "//*[contains(text(), 'Capture report views')]")
        self.report_iframe = (By.TAG_NAME, "iframe")
        self.bookmarks_dropdown_button = (By.XPATH, "//*[contains(text(), 'Saved views') or contains(text(), 'Capture view')]")
        
        self.capture_view_title = (By.XPATH, "//h1[contains(., 'Capture report views')]")

    def load_page(self):
        url = self.driver.config['powerbi_url']
        self.driver.get(url)
        time.sleep(3) 

    def open_capture_report_views_section(self):
        element = WDW(self.driver, self.delay).until(EC.presence_of_element_located(self.capture_report_views_card))
        
        self.driver.execute_script("arguments[0].scrollIntoView({block: 'center'});", element)
        time.sleep(1)
        self.driver.execute_script("arguments[0].click();", element)
        time.sleep(4)

    def get_section_title(self):
        title_element = WDW(self.driver, self.delay).until(EC.visibility_of_element_located(self.capture_view_title))
        return title_element.text
        
    def switch_to_power_bi_iframe(self):
        self.driver.switch_to.default_content()
        iframe = WDW(self.driver, self.delay + 10).until(EC.presence_of_element_located(self.report_iframe))
        self.driver.switch_to.frame(iframe)
        time.sleep(2)

    def is_bookmarks_button_displayed(self):
        button = WDW(self.driver, self.delay).until(EC.presence_of_element_located(self.bookmarks_dropdown_button))
        return button.is_displayed()
from selenium import webdriver
from selenium.webdriver.firefox.service import Service

def run_chrome_automatic():
    print("Starting Chrome")
    driver = webdriver.Chrome()
    
    driver.get("https://www.google.com")
    print(f"Chrome Page Title: {driver.title}")
    
    driver.quit()
def run_firefox_manual():
    print("\nStarting Firefox")
    gecko_path = "/Users/kacperprofic/Desktop/geckodriver" 
    
    service = Service(executable_path=gecko_path)
    driver = webdriver.Firefox(service=service)
    
    driver.get("https://www.google.com")
    print(f"Firefox Page Title: {driver.title}")
    driver.quit()

if __name__ == "__main__":
    run_chrome_automatic()
    run_firefox_manual()
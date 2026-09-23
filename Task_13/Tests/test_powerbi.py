import allure
import pytest
from Pages.powerbi import PowerBiPlaygroundPage

@allure.title("Verify 'Capture report views' title loads correctly")
def test_01_verify_capture_report_views_title(browser):
    page = PowerBiPlaygroundPage(browser)
    
    page.load_page()
    page.open_capture_report_views_section()
    
    actual_title = page.get_section_title()
    assert "Capture report views" in actual_title, f"Expected title to contain 'Capture report views', but got '{actual_title}'"

@allure.title("Verify bookmarks button inside Power BI iframe")
def test_02_verify_report_bookmarks_button(browser):
    page = PowerBiPlaygroundPage(browser)
    
    page.load_page()
    page.open_capture_report_views_section()
    page.switch_to_power_bi_iframe()
    
    is_button_visible = page.is_bookmarks_button_displayed()
    assert is_button_visible is True, "The Bookmarks button is not visible on the report UI."
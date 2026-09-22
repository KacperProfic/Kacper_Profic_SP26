import pytest
import yaml
import allure

def load_sql_config():
    with open("config_sql.yaml", "r") as stream:
        return yaml.safe_load(stream)

config_data = load_sql_config()
smoke_data = config_data["smoke_tests"]
critical_data = config_data["critical_tests"]

@allure.feature("Database Test")
@allure.story("Smoke Tests - Object Presence")
@pytest.mark.smoke
@pytest.mark.parametrize(
    "case_data", 
    smoke_data, 
    ids=[data['case_name'] for data in smoke_data]
)
def test_smoke_objects(db_cursor, case_data):
    query = case_data['query']
    expected = case_data['expected']
    
    with allure.step(f"Executing query {query}"):
        db_cursor.execute(query)
        result = db_cursor.fetchone()[0]
        
    with allure.step(f"Verifying result. Expected: {expected}, Actual: {result}"):
        assert result == expected, f"Smoke test failed for query: {query}"


@allure.feature("Database Test")
@allure.story("Critical Path - Data Integrity")
@pytest.mark.critical
@pytest.mark.parametrize(
    "case_data", 
    critical_data, 
    ids=[data['case_name'] for data in critical_data]
)
def test_critical_path(db_cursor, case_data):
    query = case_data['query']
    expected = case_data['expected']
    
    with allure.step(f"Executing query {query}"):
        db_cursor.execute(query)
        result = db_cursor.fetchone()[0]
        
    with allure.step(f"Verifying result. Expected: {expected}, Actual: {result}"):
        assert result == expected, f"Critical path test failed for query: {query}"
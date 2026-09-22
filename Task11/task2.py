import pytest
import yaml

def get_numbers_data(config_name):
    with open(config_name, 'r') as stream:
        config = yaml.safe_load(stream)
    return config['cases']


def add_numbers(a, b, c):
    try:
        return a + b + c
    except TypeError:
        raise TypeError('Please check the parameters. All of them must be numeric')


test_data = get_numbers_data('config.yaml')


@pytest.mark.smoke
@pytest.mark.parametrize(
    "case_data", 
    test_data, 
    ids=[data['case_name'] for data in test_data]
)
def test_add_numbers(case_data):
    a, b, c = case_data['input']
    expected = case_data['expected']
    
    assert add_numbers(a, b, c) == expected


@pytest.mark.critical
def test_add_invalid_types():
    a, b, c = 'a', 2, 1
    
    with pytest.raises(TypeError):
        add_numbers(a, b, c)
import os
import sys
import yaml
import pytest
import boto3
import requests
from botocore import UNSIGNED
from botocore.config import Config
from google.cloud import storage
from selenium import webdriver
from webdriver_manager.chrome import ChromeDriverManager
from selenium.webdriver.chrome.service import Service

def get_selenium_config(config_name):
    module_dir = os.path.dirname(os.path.abspath(sys.modules[__name__].__file__))
    parent_dir = os.path.dirname(module_dir)
    config_path = os.path.join(parent_dir, config_name)
    with open(config_path, 'r') as stream:
        config = yaml.safe_load(stream)
    return config['global']

@pytest.fixture(scope='function')
def provide_config():
    config = {
        'prefix': '2024/01/01/KTLX/', 
        'gcp_bucket_name': "gcp-public-data-nexrad-l2",
        'aws_bucket_name': 'unidata-nexrad-level2', 
        's3_anon_client': boto3.client('s3', region_name='us-east-1', config=Config(signature_version=UNSIGNED)),
        'gcp_storage_anon_client': storage.Client.create_anonymous_client()
    }
    return config

@pytest.fixture(scope='function')
def list_gcs_blobs(provide_config):
    config = provide_config
    blobs = config['gcp_storage_anon_client'].list_blobs(
        config['gcp_bucket_name'], 
        prefix=config['prefix']
    )
    objects = [blob.name for blob in blobs]
    return objects

@pytest.fixture(scope='function')
def list_aws_blobs(provide_config):
    config = provide_config
    response = config['s3_anon_client'].list_objects(
        Bucket=config['aws_bucket_name'], 
        Prefix=config['prefix']
    )
    objects = [content['Key'] for content in response.get('Contents', [])]
    return objects

@pytest.fixture(scope='function')
def provide_posts_data():
    url = "https://jsonplaceholder.typicode.com/posts"
    params = {"userId": 3}
    response = requests.get(url, params=params)
    response.raise_for_status()
    return response.json()

@pytest.fixture(scope="function")
def browser():
    config = get_selenium_config('config.yaml')
    service = Service(ChromeDriverManager().install())
    driver = webdriver.Chrome(service=service)
    
    driver.set_window_size(1924, 1080)
    driver.maximize_window()
    
    driver.delay = config['delay']
    driver.config = config
    
    yield driver
    driver.quit()
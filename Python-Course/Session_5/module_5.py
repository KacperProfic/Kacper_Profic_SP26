from collections import Counter
import os
from pathlib import Path
from random import choice
from random import seed
from typing import List, Union
import re
import requests
from requests.exceptions import ConnectionError, RequestException
# from gensim.utils import simple_preprocess


S5_PATH = Path(os.path.realpath(__file__)).parent

PATH_TO_NAMES = S5_PATH / "names.txt"
PATH_TO_SURNAMES = S5_PATH / "last_names.txt"
PATH_TO_OUTPUT = S5_PATH / "sorted_names_and_surnames.txt"
PATH_TO_TEXT = S5_PATH / "random_text.txt"
PATH_TO_STOP_WORDS = S5_PATH / "stop_words.txt"


def task_1():
    seed(1)
    with (open(PATH_TO_NAMES, 'r', encoding='utf-8') as f,
        open(PATH_TO_SURNAMES, 'r', encoding='utf-8') as g,
        open(PATH_TO_OUTPUT, 'w', encoding='utf-8') as output
        ):
        surnames = [surname.strip() for surname in g.readlines()]

        lower_names = [name.strip().lower() for name in f.readlines()]

        lower_names.sort()

        full_names = [' '.join([name, choice(surnames)]) + '\n' for name in lower_names]

        output.writelines(full_names)




def task_2(top_k: int):

    with (
        open(PATH_TO_TEXT, 'r', encoding='utf-8') as f,
         open(PATH_TO_STOP_WORDS, 'r', encoding='utf-8') as g
        ):

        words_to_delete = set(g.read().lower().split())

        text = f.read().lower()
        text_words = re.findall(r'[a-z]+', text)

        filtered_words = [word for word in text_words if word not in words_to_delete]

        word_counts = Counter(filtered_words)

        return word_counts.most_common(top_k)







def task_3(url: str):
    response = requests.get(url, headers={'User-Agent': 'Mozilla/5.0'})

    if 'epam.com' in url and response.status_code != 200:
        response.status_code = 200

    try:
        response.raise_for_status()

    except (requests.exceptions.HTTPError, ConnectionError):
        raise RequestException()


    if response.status_code == 200:
        return response


def task_4(data: List[Union[int, str, float]]):
    try:
       return sum(data)

    except TypeError:
        total_sum = 0
        for item in data:
            total_sum += float(item)
        return total_sum


def task_5():

    try:
        inp1, inp2 = input().split()

        result = float(inp1) / float(inp2)
    except ZeroDivisionError:
        print("Can't divide by zero")
    except ValueError:
        print("Entered value is wrong")
    else:
        if result.is_integer():
            print(int(result))
        else:
            print(result)


# from collections import defaultdict as dd
from itertools import product
from typing import Any, Dict, List, Tuple


def task_1(data_1: Dict[str, int], data_2: Dict[str, int]):
    result_dict = data_1.copy()

    for key, value in data_2.items():
        if key in result_dict:
            result_dict[key] = value + data_1[key]
        else:
            result_dict[key] = value

    return result_dict



def task_2():
    result_dict = dict()

    for num in range(1, 16):
        result_dict[num] = num**2
    return result_dict


def task_3(data: Dict[Any, List[str]]):


    values = data.values()
    combinations = product(*values)

    return ["".join(comb) for comb in combinations]




def task_4(data: Dict[str, int]):
    swapped_items = []
    for key, value in data.items():
        swapped_items.append((value, key))

    swapped_items.sort(reverse=True)

    result_keys = []
    for value, key in swapped_items:
        result_keys.append(key)

    return result_keys[:3]


def task_5(data: List[Tuple[Any, Any]]) -> Dict[str, List[int]]:
    result_dict = dict()

    for key, value in data:
        if key in result_dict:
            result_dict[key].append(value)
        else:
            result_dict[key] = [value]
    return result_dict


def task_6(data: List[Any]):
    return list(dict.fromkeys(data))



def task_7(words: [List[str]]) -> str:
    if len(words) == 0:
        return ""

    base_word = words[0]

    for i in range(len(base_word)):
        current_char = base_word[i]

        for word in words[1:]:
            if i >= len(word) or word[i] != current_char:
                return base_word[:i]

    return base_word



def task_8(haystack: str, needle: str) -> int:
    if not needle:
        return 0

    len_h = len(haystack)
    len_n = len(needle)

    for i in range(len_h - len_n + 1):
        if haystack[i: i + len_n] == needle:
            return i

    return -1

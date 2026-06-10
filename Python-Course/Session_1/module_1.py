from typing import List

from numpy.lib.function_base import iterable


def task_1(array: List[int], target: int) -> List[int]:
    array.sort()

    left = 0
    right = len(array) - 1

    while left < right:
        current_sum = array[left] + array[right]

        if current_sum == target:
            return [array[left], array[right]]

        elif current_sum < target:
            left += 1

        else:
            right -= 1

    return []


def task_2(number: int) -> int:
    reversed_num = 0

    is_negative = number < 0

    number = abs(number)
    while number > 0:

        digit = number % 10
        reversed_num = (reversed_num * 10) + digit
        number = number // 10
        
    if is_negative:
        reversed_num *= -1

    return reversed_num


def task_3(array: List[int]) -> int:
    for i in range(len(array)):
        val = abs(array[i])
        target_index = val - 1

        if array[target_index] < 0:
            return val

        array[target_index] *= -1
    return -1


def task_4(string: str) -> int:
    roman_numbers = {
        'I': 1,
        'V': 5,
        'X': 10,
        'L': 50,
        'C': 100,
        'D': 500,
        'M': 1000
    }

    total = 0
    length = len(string)

    for i in range(length):
        current_value = roman_numbers[string[i]]

        if i + 1 < length and current_value < roman_numbers[string[i + 1]]:
            total -= current_value
        else:
            total += current_value

    return total


def task_5(array: List[int]) -> int:
    min_value = array[0]

    for i in array:
        if i < min_value:
            min_value = i
    return min_value

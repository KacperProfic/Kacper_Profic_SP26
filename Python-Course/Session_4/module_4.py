PASSING_GRADE = 8


class Trainee:

    homework_points: int = 2
    lecture_points: int = 1

    def __init__(self, name, surname):
        self.name = name
        self.surname = surname
        self.visited_lectures: int = 0
        self.done_home_tasks: int = 0
        self.missed_lectures: int = 0
        self.missed_home_tasks: int = 0
        self.mark: int = 0

    def visit_lecture(self):
        self.visited_lectures += Trainee.lecture_points
        self._add_points(Trainee.lecture_points)

    def do_homework(self):
        self.done_home_tasks += Trainee.homework_points
        self._add_points(Trainee.homework_points)

    def miss_lecture(self):
        self.missed_lectures -= Trainee.lecture_points
        self._subtract_points(Trainee.lecture_points)

    def miss_homework(self):
        self.missed_home_tasks -= Trainee.homework_points
        self._subtract_points(Trainee.homework_points)

    def _add_points(self, points: int):
        self.mark = min(10, self.mark + points)

    def _subtract_points(self, points):
        self.mark = max(0, self.mark - points)

    def is_passed(self):
        if self.mark >= PASSING_GRADE:
            print("Good job!")
        else:
            print(f"You need to get {PASSING_GRADE - self.mark} more points. Try to do your best!")

    def __str__(self):
        status = (
            f"Trainee {self.name.title()} {self.surname.title()}:\n"
            f"done homework {self.done_home_tasks} points;\n"
            f"missed homework {self.missed_home_tasks} points;\n"
            f"visited lectures {self.visited_lectures} points;\n"
            f"missed lectures {self.missed_lectures} points;\n"
            f"current mark {self.mark};\n"
        )
        return status

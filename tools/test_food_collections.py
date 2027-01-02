import unittest

from food_collections import choose, classify


class FoodCollectionsTest(unittest.TestCase):
    def test_kitchens_come_from_categories_and_portugal_also_from_its_shelves(self):
        self.assertEqual(classify(['en:hummus'], ['en:france']), {'arabian': False})
        self.assertEqual(classify(['en:hummus'], ['en:lebanon', 'en:portugal']), {'arabian': True, 'portuguese': True})
        self.assertEqual(classify(['en:waters'], ['en:portugal']), {'portuguese': True})
        self.assertEqual(classify(['en:waters'], ['en:italy']), {})

    def test_what_brazil_has_is_left_out_and_the_order_never_changes(self):
        def food(code, origin, scans):
            return {'code': code, 'kitchens': {'italian': origin}, 'labels': ['vegan'], 'scans': scans}
        foods = [food('3', False, 900), food('1', True, 1), food('2', True, 5), food('9', True, 99), food('0', True, 1)]
        chosen = choose(foods, {'9'}, limit=3)
        self.assertEqual([code for code, _ in chosen['italian']], ['2', '0', '1'])
        self.assertEqual(choose(list(reversed(foods)), {'9'}, limit=3), chosen)
        self.assertEqual(chosen['american'], [])


if __name__ == '__main__':
    unittest.main()

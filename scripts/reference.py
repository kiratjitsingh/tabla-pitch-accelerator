def estimate_lag(samples, min_lag, max_lag):

    best_lag = 0
    best_score = 0

    count = len(samples) - max_lag

    for lag in range(min_lag, max_lag + 1):

        score = 0

        for i in range(count):
            score += samples[i] * samples[i + lag]

        if score > best_score:
            best_score = score
            best_lag = lag

    return best_lag, best_score


# Numerical test vectors with known periods
tests = [
    ([3, 8, 1, -6, -7, 1] * 8, 2, 12, 6),
    ([2, -5, 9, 1, -3, 4, -8, 0] * 8, 2, 16, 8),
    ([0] * 48, 2, 12, 0)
]

if __name__ == "__main__":

    for samples, minimum, maximum, expected in tests:

        lag, score = estimate_lag(
            samples, minimum, maximum
        )

        assert lag == expected

        print(f"PASS: lag={lag}, score={score}")

    print("ALL REFERENCE TESTS PASSED")

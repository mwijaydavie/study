"""Build original, worked StudyDesk notes from the supplied worksheet figures.

Uses only the standard library. Keep the original PDFs outside the public app.
Run: python3 scripts/generate-worked-practice.py [--check]
"""

from decimal import Decimal as D, ROUND_HALF_UP, localcontext
from fractions import Fraction as F
from itertools import combinations
from pathlib import Path
import json
import sys

ROOT = Path(__file__).resolve().parents[1]
DEST = ROOT / 'src' / 'data' / 'worked-practice.json'


def step(title, text, table=None):
    result = {'title': title, 'text': text}
    if table is not None:
        result['table'] = table
    return result


def tzs(value):
    return f'TZS {D(value).quantize(D("0.01"), rounding=ROUND_HALF_UP):,.2f}'


def decimal(value, digits=10):
    return f'{value:.{digits}f}'.rstrip('0').rstrip('.')


def tvm_question(number, pages, topic, title, prompt, steps, answer):
    return dict(number=number, pages=pages, topic=topic, title=title,
                prompt=prompt, steps=steps, answer=answer)


def tvm():
    q = []
    for no, principal, rate, years, noun, title in [
        (1, 5_000_000, 8, 3, 'An investment', 'Interest and maturity value'),
        (2, 2_500_000, 10, 4, 'A loan', 'Interest on a loan'),
    ]:
        r = D(rate) / 100
        interest = principal * r * years
        total = principal + interest
        q.append(tvm_question(no, [1], 'Simple interest', title,
            f'{noun} of TZS {principal:,} runs for {years} years at {rate}% simple interest per year. '
            'Find the interest and the total at maturity.', [
                step('Write the data', f'P = {principal:,}\nr = {rate}/100 = {decimal(r)} per year\nt = {years} years'),
                step('Interest stays on the original principal', f'I = P × r × t\nI = {principal:,} × {decimal(r)} × {years}\nI = {tzs(interest)}'),
                step('Add the principal back', f'A = P + I\nA = {principal:,} + {interest:,.0f}\nA = {tzs(total)}. This is the total, not just interest.'),
            ], f'Interest: {tzs(interest)}\nTotal: {tzs(total)}'))
    for no, principal, total, years, noun in [
        (3, 6_000_000, 7_440_000, 3, 'An investment'),
        (5, 7_500_000, 9_750_000, 5, 'A loan'),
    ]:
        interest = total - principal
        r = D(interest) / (principal * years)
        answer = f'{decimal(r * 100)}% per year'
        q.append(tvm_question(no, [1], 'Simple interest', 'Find the annual rate',
            f'{noun} starts at TZS {principal:,} and reaches TZS {total:,} in {years} years using simple interest. Find the annual rate.', [
                step('Separate interest from the total', f'I = A − P\nI = {total:,} − {principal:,} = {tzs(interest)}'),
                step('Make r the subject', f'I = P × r × t\nr = I ÷ (P × t)\nr = {interest:,} ÷ ({principal:,} × {years})\nr = {decimal(r)}'),
                step('Convert the decimal to percent', f'{decimal(r)} × 100 = {answer}. The rate applies to the original principal each year.'),
            ], answer))
    principal, r, interest = 4_000_000, D('.12'), 1_920_000
    years = D(interest) / (principal * r)
    q.append(tvm_question(4, [1], 'Simple interest', 'Find the time',
        'TZS 4,000,000 earns 12% simple interest per year. How many years are needed to earn TZS 1,920,000 in interest?', [
            step('Identify the target', 'P = 4,000,000; r = 12/100 = 0.12.\n1,920,000 is the interest, not the maturity amount.'),
            step('Find interest per year', f'P × r = {principal:,} × 0.12 = {tzs(principal * r)} per year.'),
            step('Solve for t', f't = I ÷ (P × r)\nt = {interest:,} ÷ {principal * r:,.0f} = {years} years.'),
        ], f'{years} years'))

    frequencies = {1: 'annually', 2: 'semi-annually', 4: 'quarterly', 12: 'monthly'}
    for no, p, rate, years, count, both, pages, noun, title in [
        (6, 10_000_000, 8, 5, 1, True, [1, 2], 'An investment', 'Future value and compound interest'),
        (7, 3_000_000, 12, 4, 1, False, [2], 'A deposit', 'Annual compounding'),
        (8, 15_000_000, 10, 6, 1, False, [2], 'An investment', 'Six years of compounding'),
        (9, 20_000_000, 9, 8, 1, False, [2], 'An account', 'Eight-year account balance'),
        (11, 5_000_000, 12, 4, 2, False, [2], 'An investment', 'Semi-annual compounding'),
        (12, 8_000_000, 10, 3, 4, False, [2], 'A savings deposit', 'Quarterly savings'),
        (13, 12_000_000, 15, 2, 12, False, [2], 'An investment', 'Monthly maturity value'),
        (14, 7_000_000, 14, 5, 4, False, [2], 'A bank deposit', 'Twenty quarterly periods'),
        (15, 25_000_000, 18, 3, 12, True, [3], 'An investment', 'Monthly value and interest earned'),
        (31, 25_000_000, 10, 5, 1, True, [4, 5], 'An investment', 'Mixed practice: future value'),
        (35, 50_000_000, 15, 4, 1, False, [5], 'A loan with no repayments', 'Mixed practice: loan balance'),
    ]:
        r = D(rate) / 100
        i, n = r / count, years * count
        growth = (1 + i) ** n
        fv = p * growth
        prompt = (f'{noun} starts at TZS {p:,} at {rate}% interest per year, '
                  f'compounded {frequencies[count]} for {years} years. ' if no != 35 else
                  f'A borrower takes TZS {p:,} at {rate}% compound interest and makes no repayments for {years} years. ')
        prompt += 'Find the balance at the end.' if not both else 'Find the future value and compound interest earned.'
        steps = []
        if no == 35:
            steps.append(step('State the assumption', 'The question does not specify the compounding frequency. Assume annual compounding; a different frequency would change the balance.'))
        steps.extend([
            step('Match the rate and the periods', f'Annual rate = {rate}/100 = {decimal(r)}.\n'
                 f'Periods per year, m = {count}.\ni = {decimal(r)} ÷ {count} = {decimal(i)} per period.\n'
                 f'n = {years} × {count} = {n} periods.'),
            step('Grow the lump sum', f'FV = P × (1 + i)^n\nFV = {p:,} × ({decimal(1 + i)})^{n}\n'
                 f'Growth factor ≈ {decimal(growth)}.\nFV ≈ {tzs(fv)}.'),
        ])
        answer = f'Future value: {tzs(fv)}' if no != 35 else f'Loan balance: {tzs(fv)}'
        if both:
            steps.append(step('Find interest only', f'CI = FV − P\nCI ≈ {tzs(fv)} − {tzs(p)}\nCI ≈ {tzs(fv - p)}.'))
            answer += f'\nCompound interest: {tzs(fv - p)}'
        elif no == 35:
            steps.append(step('Read it as a debt', 'The future value is what is owed, not what the borrower earns.'))
        q.append(tvm_question(no, pages, 'Compound interest', title, prompt, steps, answer))
    r10 = D(2) ** (D(1) / D(9)) - 1
    q.append(tvm_question(10, [2], 'Compound interest', 'Rate that doubles an investment',
        'A principal doubles after 9 years with compound interest. Find the annual compound rate.', [
            step('Use the ratio FV/P', '(1 + r)^9 = FV/P\nThe principal cancels: FV/P = 2.'),
            step('Undo the ninth power', f'1 + r = 2^(1/9)\nr = 2^(1/9) − 1\nr ≈ {decimal(r10)}'),
            step('Write the annual rate', f'r ≈ {r10 * 100:.4f}% per year. Dividing 100% by 9 would use simple interest instead.'),
        ], f'Approximately {r10 * 100:.4f}% per year'))

    for no, f, rate, years, title in [
        (16, 15_000_000, 10, 4, 'Discount a future receipt'),
        (17, 50_000_000, 12, 6, 'Present value for a company'),
        (18, 30_000_000, 9, 5, 'Amount to invest today'),
        (19, 80_000_000, 11, 8, 'Present value of a machine receipt'),
        (20, 100_000_000, 15, 7, 'Discount a future payment'),
        (32, 100_000_000, 12, 8, 'Mixed practice: target future amount'),
    ]:
        r = D(rate) / 100
        divisor = (1 + r) ** years
        pv = D(f) / divisor
        prompt = (f'The target is TZS {f:,} in {years} years. At {rate}% compounded annually, how much should be invested now?'
                  if no in (18, 32) else
                  f'A single {"machine receipt" if no == 19 else "cash flow"} of TZS {f:,} occurs in {years} years. '
                  f'Use a {rate}% annual discount rate to find its present value.')
        q.append(tvm_question(no, [5] if no == 32 else [3], 'Present value', title, prompt, [
            step('Draw the timeline', f'Now: PV = ?\nYear {years}: FV = TZS {f:,}.\nMove backward, so divide instead of multiplying.'),
            step('Substitute the annual rate', f'r = {rate}/100 = {decimal(r)}\nPV = FV ÷ (1 + r)^n\nPV = {f:,} ÷ ({decimal(1 + r)})^{years}\n'
                 f'PV = {f:,} ÷ {decimal(divisor)} (shown rounded).'),
            step('Read the result in today’s money', f'PV ≈ {tzs(pv)}. With a positive discount rate, it must be smaller than the future amount.'),
        ], f'Present value: {tzs(pv)}'))

    for no, pages, pmt, rate, years, future, explicit, title, scenario in [
        (21, [3], 2_000_000, 10, 5, True, True, 'Retirement deposits', 'A saver deposits'),
        (22, [3, 4], 5_000_000, 8, 6, True, False, 'Equipment replacement fund', 'A company sets aside'),
        (23, [4], 1_500_000, 12, 8, True, False, 'Annual contributions', 'An investor contributes'),
        (24, [4], 3_000_000, 9, 10, True, False, 'Ten-year savings plan', 'A savings scheme takes deposits of'),
        (25, [4], 2_500_000, 11, 7, True, True, 'Savings for a farmer', 'A farmer deposits'),
        (26, [4], 4_000_000, 8, 10, False, False, 'Value of retirement income', 'A retiree expects to receive'),
        (27, [4], 10_000_000, 12, 6, False, False, 'Value of business receipts', 'A business receives'),
        (28, [4], 3_500_000, 10, 8, False, False, 'Value of investment cash flows', 'An investment generates'),
        (29, [4], 15_000_000, 14, 5, False, False, 'Project receipts at a required return', 'A project generates'),
        (30, [4], 6_000_000, 9, 7, False, False, 'Value of lease payments', 'A lease calls for'),
        (33, [5], 2_000_000, 10, 10, True, True, 'Mixed practice: annuity FV', 'An investor deposits'),
        (34, [5], 12_000_000, 13, 6, False, False, 'Mixed practice: annuity PV', 'A machine generates'),
    ]:
        r = D(rate) / 100
        factor = ((1 + r) ** years - 1) / r if future else (1 - (1 + r) ** (-years)) / r
        # Check the closed-form factor against each dated cash flow.
        total = D(pmt) * factor
        individual = sum(D(pmt) * (1 + r) ** (years - year if future else -year) for year in range(1, years + 1))
        assert abs(individual - total) < D('1e-24')
        target = 'the accumulated future value' if future else 'the present value of all payments'
        timing = 'at the end of each year' if explicit else 'each year'
        form = 'FV' if future else 'PV'
        expr = '((1+r)^n − 1)/r' if future else '(1 − (1+r)^−n)/r'
        sub = f'(({decimal(1+r)})^{years} − 1)' if future else f'(1 − ({decimal(1+r)})^−{years})'
        note = ('The question gives end-of-year deposits, so payments are at t = 1 through n.' if explicit else
                'Assume end-of-year payments (ordinary annuity), consistent with the formula sheet on p. 6. Beginning-of-year timing would give a different answer.')
        q.append(tvm_question(no, pages, 'Annuities', title,
            f'{scenario} TZS {pmt:,} {timing} for {years} years. The annual {"interest" if future else "discount"} rate is {rate}%. Find {target}.', [
                step('Put payments on the timeline', note),
                step('Pick the ordinary annuity formula', f'{form} = PMT × [{expr}]\n'
                     f'PMT = {pmt:,}; r = {decimal(r)}; n = {years}.\n{form} = {pmt:,} × [{sub} ÷ {decimal(r)}].'),
                step('Multiply by the annuity factor', f'Factor ≈ {decimal(factor)}.\n{form} ≈ {tzs(total)}. '
                     + ('The last deposit earns no interest by the end of the final year.' if future else 'The first payment is discounted one year, not zero.')),
            ], f'{"Future value" if future else "Present value"}: {tzs(total)}'))
    return sorted(q, key=lambda item: item['number'])


ST119 = [
    (1, [1], 15, 'Bakery', ('cakes', 'bread loaves'), (50, 30),
     [('Flour', (2, 1), 20, 'kg'), ('Sugar', (1, 2), 16, 'kg')]),
    (2, [2], 15, 'Phones and tablets', ('phones', 'tablets'), (120, 80),
     [('Assembly', (3, 2), 36, 'hours'), ('Testing', (1, 2), 20, 'hours')]),
    (3, [2], 15, 'Maize and beans', ('maize bags', 'bean bags'), (40, 30),
     [('Land', (1, 1), 12, 'acres'), ('Labour', (2, 1), 18, 'hours')]),
    (4, [3], 20, 'Factory products', ('units of A', 'units of B', 'units of C'), (5, 4, 3),
     [('Cutting', (2, 1, 1), 20, 'hours'), ('Assembly', (1, 3, 2), 30, 'hours'), ('Finishing', (1, 1, 2), 16, 'hours')]),
    (5, [3, 4], 20, 'Chairs, tables and desks', ('chairs', 'tables', 'desks'), (30, 50, 40),
     [('Wood', (1, 2, 1), 100, 'units'), ('Labour', (2, 1, 2), 120, 'hours'), ('Machine time', (1, 1, 3), 90, 'hours')]),
    (6, [4], 20, 'Juice production', ('litres of orange juice', 'litres of mango juice', 'litres of apple juice'), (60, 50, 40),
     [('Fruits', (2, 1, 1), 80, 'kg'), ('Sugar', (1, 2, 1), 70, 'kg'), ('Bottles', (1, 1, 2), 60, 'units')]),
]


def vertex_max(resources, gains):
    """Independent 2–3 variable check: intersect every set of active limits."""
    n = len(gains)
    limits = [(*a, bound) for _, a, bound, _ in resources]
    limits += [tuple(-int(i == j) for j in range(n)) + (0,) for i in range(n)]
    values = []
    for active in combinations(limits, n):
        rows = [list(map(F, a)) for a in active]
        for j in range(n):
            pivot = next((i for i in range(j, n) if rows[i][j]), None)
            if pivot is None:
                break
            rows[j], rows[pivot] = rows[pivot], rows[j]
            rows[j] = [entry / rows[j][j] for entry in rows[j]]
            for i in range(n):
                if i != j:
                    rows[i] = [a - rows[i][j] * b for a, b in zip(rows[i], rows[j])]
        else:
            point = tuple(row[-1] for row in rows)
            if all(sum(x * a for x, a in zip(point, row)) <= row[-1] for row in limits):
                values.append((sum(p * x for p, x in zip(gains, point)), point))
    opt = max(z for z, _ in values)
    return opt, {p for z, p in values if z == opt}


def simplex(item):
    number, pages, marks, title, products, gains, resources = item
    n, m = len(products), len(resources)
    xs = [f'x{c}' for c in '₁₂₃'[:n]]
    ss = [f's{c}' for c in '₁₂₃'[:m]]
    names = xs + ss
    cj = (*gains, *[0] * m)
    expr = lambda coeffs: ' + '.join(f'{a if a != 1 else ""}{x}' for a, x in zip(coeffs, xs))
    objective = expr(gains)
    variables = '\n'.join(f'{x} = quantity of {p}.' for x, p in zip(xs, products))
    constraints = '\n'.join(f'{label}: {expr(a)} ≤ {b} {unit}' for label, a, b, unit in resources)
    slack = '\n'.join(f'{expr(a)} + {s} = {b}' for (_, a, b, _), s in zip(resources, ss))
    a, b, c = (3, 2, 8) if marks == 15 else (4, 3, 11)
    prompt = (f'{title} · {marks} marks\n\n{variables}\n\nProfit per unit: '
              + '; '.join(f'{x} earns Sh {p}' for x, p in zip(xs, gains)) + '.\n\n'
              + constraints + f'\n\n(a) Formulate the maximization model. [{a}]\n(b) Convert to standard form. [{b}]\n'
              f'(c) Solve by Simplex and show each tableau. [{c}]\n(d) State the best plan and profit. [2]')
    steps = [
        step('1. Define the variables and objective', f'{variables}\n\nMax Z = {objective}.\n{constraints}\n'
             f'{", ".join(xs)} ≥ 0. Resource coefficients show use per unit of production.'),
        step('2. Add one slack to each constraint', f'Slack = limit − amount used. A separate nonnegative slack makes each ≤ an =.\n\n'
             f'{slack}\n\nMax Z = {objective} + ' + ' + '.join(f'0{s}' for s in ss) + '.\n'
             f'{", ".join(names)} ≥ 0.\n\nStart with all x values at 0. Each slack starts at its own RHS; their Cb entries are 0.'),
    ]
    table = [[F(x) for x in (*a, *(int(i == j) for j in range(m)), bound)]
             for i, (_, a, bound, _) in enumerate(resources)]
    basis = list(range(n, n + m))
    pivots = 0
    while True:
        cb = [cj[j] for j in basis]
        zj = [sum(c * r for c, r in zip(cb, col)) for col in zip(*table)]
        delta = [c - z for c, z in zip(cj, zj)]
        j = max(range(n + m), key=delta.__getitem__)
        improving = delta[j] > 0
        ratios = [row[-1] / row[j] if improving and row[j] > 0 else None for row in table]
        present = [i for i in range(m) if ratios[i] is not None]
        lead = 'Zj = sum of Cb × entries in its column. The Zj value under RHS is the current Z. Cj stays fixed.'
        if improving:
            assert present, 'Expected a bounded model'
            i = min(present, key=lambda i: (ratios[i], basis[i]))
            pivot = table[i][j]
            product = ' + '.join(f'{c} × ({row[j]})' for c, row in zip(cb, table))
            lead += (f'\nFor {names[j]}: Zj = {product} = {zj[j]}.\n'
                     f'Cj − Zj = {cj[j]} − ({zj[j]}) = {delta[j]}.\n\n{names[j]} enters: score {delta[j]} is the largest positive Cj−Zj (take the first column on a tie).\n'
                     + '\n'.join(f'{names[b]} row: {row[-1]} ÷ {row[j]} = {ratio}' if ratio is not None else
                                 f'{names[b]} row: skip coefficient {row[j]} (not positive).'
                                 for b, row, ratio in zip(basis, table, ratios))
                     + f'\n{names[basis[i]]} leaves: smallest valid ratio is {ratios[i]}. Pivot = {pivot}.')
        else:
            lead += '\n\nThere is no positive Cj−Zj and all RHS values are nonnegative. Stop: this basis is optimal.'
        matrix = [
            ['', 'Cj', *map(str, cj), '', ''],
            ['Cb', 'BV', *names, 'RHS', 'Ratio'],
            *[[str(c), names[b], *map(str, row), '—' if ratio is None else str(ratio)]
              for c, b, row, ratio in zip(cb, basis, table, ratios)],
            ['', 'Zj', *map(str, zj), ''],
            ['', 'Cj−Zj', *map(str, delta), '', ''],
        ]
        steps.append(step(f'Tableau {pivots} · ' + ('Choose the pivot' if improving else 'Optimal'), lead, matrix))
        if not improving:
            break
        new = [v / pivot for v in table[i]]
        row_text = lambda row: '[' + ', '.join(map(str, row)) + ']'
        work = [f'R{i + 1} = R{i + 1} ÷ {pivot}: {row_text(new)}.']
        for k, row in enumerate(table):
            if i == k or not row[j]:
                continue
            old = row[j]
            table[k] = [a - old * b for a, b in zip(row, new)]
            work.append(f'R{k + 1} = R{k + 1} − ({old}) × new R{i + 1}: {row_text(table[k])}.')
        table[i] = new
        basis[i] = j
        steps.append(step(f'Pivot {pivots + 1} · Divide, then clear the column',
            'The bracketed entries run from x₁ through RHS. Apply every operation to the whole row.\n\n'
            + '\n'.join(work) + f'\n\nChange BV to {names[j]} and Cb to {cj[j]} in the pivot row.'))
        pivots += 1
        assert pivots < 16

    solution = [F(0)] * (n + m)
    for b, row in zip(basis, table):
        solution[b] = row[-1]
    z = zj[-1]
    optimum, points = vertex_max(resources, gains)
    assert z == optimum and tuple(solution[:n]) in points
    assert all(sum(a * x for a, x in zip(row, solution)) + s == b
               for (_, row, b, _), s in zip(resources, solution[n:]))
    plan = ', '.join(f'{x} = {v}' for x, v in zip(xs, solution))
    slack_text = '\n'.join(f'{label}: {s} {unit} unused.' for (label, _, _, unit), s in zip(resources, solution[n:]))
    interpretations = [f'{plan}. Set all nonbasic variables to 0, and read the basic variables from RHS.',
                       f'Z = ' + ' + '.join(f'{p} × ({v})' for p, v in zip(gains, solution)) + f' = Sh {z}.', slack_text]
    if len(points) > 1:
        alternate = next(p for p in sorted(points) if p != tuple(solution[:n]))
        other = ', '.join(f'{x} = {v}' for x, v in zip(xs, alternate))
        interpretations.append(f'Alternate optimum: {other}. Both points satisfy the limits and yield the same Z; so does every point between them.')
        if number == 2:
            interpretations.append('Why? x₂ is nonbasic with a zero Cj−Zj. Let x₂ enter: the ratios are 12 ÷ (2/3) = 18 and 8 ÷ (4/3) = 6. '
                                   'The second row limits x₂ to 6; x₁ then equals 12 − (2/3) × 6 = 8. '
                                   'Check profit: 120 × 8 + 80 × 6 = Sh 1440.')
    if any(x.denominator > 1 for x in solution[:n]):
        interpretations.append('This is a continuous LP answer. Do not round the quantities and assume the result is feasible or optimal; whole items would require an integer model.')
    steps.append(step('Read and check the production plan', '\n\n'.join(interpretations)))
    return dict(number=number, pages=pages, topic='Simplex', title=title, prompt=prompt,
                steps=steps, answer=f'{plan}\nMaximum profit: Sh {z}')


def build():
    with localcontext() as ctx:
        ctx.prec = 40
        finance = tvm()
    assert [q['number'] for q in finance] == list(range(1, 36))
    return {
        'tvm-questions': dict(code='FN200', title='TVM calculation practice', source='TVM_QUESTIONS[1].pdf',
            intro='35 questions: simple interest, compounding, discounting and annuities. Try the question first. Keep intermediate values unrounded and round money at the end.', questions=finance),
        'simplex-activities': dict(code='ST119', title='Simplex student activities', source='STUDENT ACTIVITIES-BBIT2.pdf',
            intro='Six production problems, from writing the model and adding each slack to every pivot. Cj stays on top; Cb and BV stay on the left.', questions=[simplex(item) for item in ST119]),
    }


if __name__ == '__main__':
    result = json.dumps(build(), ensure_ascii=False, indent=2) + '\n'
    if '--check' in sys.argv:
        if DEST.read_text() != result:
            sys.exit('Worked practice is stale. Run scripts/generate-worked-practice.py.')
        print('Verified 35 TVM solutions and six Simplex solutions.')
    else:
        DEST.write_text(result)

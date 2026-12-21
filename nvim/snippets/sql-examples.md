# SQL snippet examples

Custom lowercase snippets live in `sql.json` (same directory). Trigger them in
normal Insert mode via blink.cmp completion.

## `cte`
```sql
with cte as (
    select *
    from orders
)
select *
from cte;
```

## `wrow`
```sql
select
    customer_id,
    order_id,
    row_number() over (
        partition by customer_id
        order by order_date desc
    ) as rn
from orders;
```

## `wrank` / `wdense`
```sql
-- rank: ties share rank, gaps after (1, 2, 2, 4)
select salary,
       rank() over (partition by department order by salary desc) as rnk
from employees;

-- dense_rank: ties share rank, no gaps (1, 2, 2, 3)
select salary,
       dense_rank() over (partition by department order by salary desc) as drnk
from employees;
```

## `wlag` / `wlead`
```sql
select order_date,
       amount,
       lag(amount) over (partition by customer_id order by order_date) as prev_amount,
       lead(amount) over (partition by customer_id order by order_date) as next_amount
from orders;
```

## `wdelta`
```sql
select order_date,
       amount - lag(amount) over (
           partition by customer_id
           order by order_date
       ) as delta
from orders;
```

## `wrun`
```sql
select order_date,
       amount,
       sum(amount) over (
           partition by customer_id
           order by order_date
           rows between unbounded preceding and current row
       ) as running_total
from orders;
```

## `wavg`
```sql
select order_date,
       avg(amount) over (
           partition by customer_id
           order by order_date
           rows between 6 preceding and current row
       ) as moving_avg
from orders;
```

## `wntile`
```sql
select customer_id,
       sum(amount) as total,
       ntile(4) over (order by sum(amount) desc) as bucket
from orders
group by customer_id;
```

## `wpct`
```sql
select order_id,
       amount,
       round(100.0 * amount / sum(amount) over (), 2) as pct_of_total
from orders;
```

## `topn`
```sql
with ranked as (
    select *,
        row_number() over (
            partition by department
            order by salary desc
        ) as rn
    from employees
)
select *
from ranked
where rn <= 2;
```

## `dedup`
```sql
with ranked as (
    select *,
        row_number() over (
            partition by customer_id
            order by updated_at desc
        ) as rn
    from customers
)
select *
from ranked
where rn = 1;
```

## `nth`
```sql
select distinct salary
from employees
order by salary desc
limit 1 offset 1;  -- 2nd highest
```

## `condagg`
```sql
select department,
    count(*) filter (where salary > 100000) as high_earners,
    sum(case when hire_date >= '2020-01-01' then salary else 0 end) as recent_payroll
from employees
group by department;
```

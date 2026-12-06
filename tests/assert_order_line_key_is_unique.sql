-- Custom test: the primary key of fct_order_lines is order_id + line_no, which dbt's built-in
-- unique test cannot check for two columns. Returns any pair that appears more than once.
-- A repeated pair would double that line in every revenue report.

select order_id, line_no, count(*) as copies
from {{ ref('fct_order_lines') }}
group by order_id, line_no
having count(*) > 1

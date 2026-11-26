
CREATE SUBSCRIPTION sub_sales_r1
    CONNECTION :'conn_r1'
    PUBLICATION pub_sales_r1
    WITH (copy_data = true, origin = none);

CREATE SUBSCRIPTION sub_sales_r2
    CONNECTION :'conn_r2'
    PUBLICATION pub_sales_r2
    WITH (copy_data = true, origin = none);

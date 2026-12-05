import holidays
from snowflake.snowpark.functions import col

# Stays in Snowpark: pandas round-trips fail in Snowflake's stored procedures ("Unsupported statement type 'PUT_FILES'")

def model(dbt, session):

    dbt.config(
        materialized="table",
        python_version="3.11",
        packages=["holidays"]
        )
    my_sql_model_df = dbt.ref("stablecoin_activity_per_day")

    french_holidays = list(holidays.France(years=range(2015, 2031)).keys())

    return my_sql_model_df.with_column("IS_HOLIDAY", col("DATE").isin(french_holidays))

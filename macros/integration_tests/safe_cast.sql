{% macro safe_cast(field, sql_type_or_logical) %}
  {% set adapter = target.type %}

  {% set logical_type_map = {
    'string': {
      'postgres': 'TEXT',
      'sqlserver': 'VARCHAR',
      'bigquery': 'STRING',
      'snowflake': 'VARCHAR',
      'databricks': 'STRING',
      'trino': 'VARCHAR',
      'redshift': 'VARCHAR(65535)'
    },
    'integer': {
      'postgres': 'NUMERIC',
      'sqlserver': 'FLOAT',
      'bigquery': 'FLOAT64',
      'snowflake': 'FLOAT',
      'databricks': 'DOUBLE',
      'trino': 'DOUBLE',
      'redshift': 'INTEGER'
    },
    'date': {
      'postgres': 'DATE',
      'sqlserver': 'DATE',
      'bigquery': 'DATE',
      'snowflake': 'DATE',
      'databricks': 'DATE',
      'trino': 'DATE',
      'redshift': 'DATE'
    },
    'timestamp': {
      'postgres': 'TIMESTAMP',
      'sqlserver': 'DATETIME2',
      'bigquery': 'TIMESTAMP',
      'snowflake': 'TIMESTAMP',
      'databricks': 'TIMESTAMP',
      'trino': 'TIMESTAMP',
      'redshift': 'TIMESTAMP'
    }
  } %}

  {% set adapters_with_type_overrides = ['redshift'] %}
  {% set mapped_type = logical_type_map.get(sql_type_or_logical, {}).get(adapter) %}

  {% if adapter in adapters_with_type_overrides and mapped_type is not none %}
    {% set resolved_type = mapped_type %}
  {% elif execute %}
    {% set resolved_type = (
      api.Column.translate_type(sql_type_or_logical)
      if api.Column is defined and api.Column.translate_type is defined
      else mapped_type or sql_type_or_logical
    ) %}
  {% else %}
    {% set resolved_type = sql_type_or_logical %}
  {% endif %}

  cast({{ field }} as {{ resolved_type }})

{% endmacro %}

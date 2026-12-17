{% macro upload_test_executions(tests) -%}
    {{ return(adapter.dispatch("get_test_executions_dml_sql", "dbt_artifacts")(tests)) }}
{%- endmacro %}

{% macro default__get_test_executions_dml_sql(tests) -%}
    {% if tests != [] %}
        {% set test_execution_values %}
        select
            {{ adapter.dispatch('column_identifier', 'dbt_artifacts')(1) }},
            {{ adapter.dispatch('column_identifier', 'dbt_artifacts')(2) }},
            {{ adapter.dispatch('column_identifier', 'dbt_artifacts')(3) }},
            {{ adapter.dispatch('column_identifier', 'dbt_artifacts')(4) }},
            {{ adapter.dispatch('column_identifier', 'dbt_artifacts')(5) }},
            {{ adapter.dispatch('column_identifier', 'dbt_artifacts')(6) }},
            {{ adapter.dispatch('column_identifier', 'dbt_artifacts')(7) }},
            {{ adapter.dispatch('column_identifier', 'dbt_artifacts')(8) }},
            {{ adapter.dispatch('column_identifier', 'dbt_artifacts')(9) }},
            {{ adapter.dispatch('column_identifier', 'dbt_artifacts')(10) }},
            {{ adapter.dispatch('column_identifier', 'dbt_artifacts')(11) }},
            {{ adapter.dispatch('column_identifier', 'dbt_artifacts')(12) }},
            {{ adapter.dispatch('parse_json', 'dbt_artifacts')(adapter.dispatch('column_identifier', 'dbt_artifacts')(13)) }},
            {{ adapter.dispatch('column_identifier', 'dbt_artifacts')(14) }},
            {{ adapter.dispatch('column_identifier', 'dbt_artifacts')(15) }}
        from values
        {% for test in tests -%}
            (
                '{{ invocation_id }}', {# command_invocation_id #}
                '{{ test.node.unique_id }}', {# node_id #}
                '{{ run_started_at }}', {# run_started_at #}

                {% set config_full_refresh = test.node.config.full_refresh %}
                {% if config_full_refresh is none %}
                    {% set config_full_refresh = flags.FULL_REFRESH %}
                {% endif %}
                '{{ config_full_refresh }}', {# was_full_refresh #}

                '{{ test.thread_id }}', {# thread_id #}
                '{{ test.status }}', {# status #}

                {% set compile_started_at = (test.timing | selectattr("name", "eq", "compile") | first | default({}))["started_at"] %}
                {% if compile_started_at %}'{{ compile_started_at }}'{% else %}null{% endif %}, {# compile_started_at #}
                {% set query_completed_at = (test.timing | selectattr("name", "eq", "execute") | first | default({}))["completed_at"] %}
                {% if query_completed_at %}'{{ query_completed_at }}'{% else %}null{% endif %}, {# query_completed_at #}

                {{ test.execution_time }}, {# total_node_runtime #}
                null, {# rows_affected not available in Databricks #}
                {{ test.failures if test.failures is not none and test.failures != '' else 'null' }}, {# failures #}
                '{{ test.message | replace("\\", "\\\\") | replace("'", "\\'") | replace('"', '\\"') }}', {# message #}
                '{{ tojson(test.adapter_response) | replace("\\", "\\\\") | replace("'", "\\'") | replace('"', '\\"') }}', {# adapter_response #}
                {#- dbt Core puts compiled SQL on the result's node; the Fusion engine puts it on the result. -#}
                {% set compiled_code = test.node.compiled_code or test.compiled_code %}
                {% if compiled_code and not var('dbt_artifacts_exclude_compiled_sql', false) %}
                    '{{ compiled_code | replace("\\", "\\\\") | replace("'", "\\'") | replace("\n", "\\n") }}'
                {% else %}
                    null
                {% endif %}, {# compiled_sql #}
                {{ "'" ~ test.node.relation_name | replace("\\", "\\\\") | replace("'", "\\'") ~ "'" if test.node.relation_name else 'null' }} {# audit_table_name: set when the test stores failures #}
            )
            {%- if not loop.last %},{%- endif %}
        {%- endfor %}
        {% endset %}
        {{ test_execution_values }}
    {% else %} {{ return("") }}
    {% endif %}
{% endmacro -%}

{% macro bigquery__get_test_executions_dml_sql(tests) -%}
    {% if tests != [] %}
        {% set test_execution_values %}
        {% for test in tests -%}
            (
                '{{ invocation_id }}', {# command_invocation_id #}
                '{{ test.node.unique_id }}', {# node_id #}
                '{{ run_started_at }}', {# run_started_at #}

                {% set config_full_refresh = test.node.config.full_refresh %}
                {% if config_full_refresh is none %}
                    {% set config_full_refresh = flags.FULL_REFRESH %}
                {% endif %}
                {{ config_full_refresh }}, {# was_full_refresh #}

                '{{ test.thread_id }}', {# thread_id #}
                '{{ test.status }}', {# status #}

                {% set compile_started_at = (test.timing | selectattr("name", "eq", "compile") | first | default({}))["started_at"] %}
                {% if compile_started_at %}'{{ compile_started_at }}'{% else %}null{% endif %}, {# compile_started_at #}
                {% set query_completed_at = (test.timing | selectattr("name", "eq", "execute") | first | default({}))["completed_at"] %}
                {% if query_completed_at %}'{{ query_completed_at }}'{% else %}null{% endif %}, {# query_completed_at #}

                {{ test.execution_time }}, {# total_node_runtime #}
                null, {# rows_affected not available in Databricks #}
                {{ test.failures if test.failures is not none and test.failures != '' else 'null' }}, {# failures #}
                '{{ test.message | replace("\\", "\\\\") | replace("'", "\\'") | replace('"', '\\"') | replace("\n", "\\n") }}', {# message #}
                {{ adapter.dispatch('parse_json', 'dbt_artifacts')('"""' ~ (tojson(test.adapter_response) | replace("\\", "\\\\") | replace("'", "\\'") | replace('"', '\\"')) ~ '"""') }}, {# adapter_response #}

                {#- dbt Core puts compiled SQL on the result's node; the Fusion engine puts it on the result. -#}
                {% set compiled_code = test.node.compiled_code or test.compiled_code %}
                {% if compiled_code and not var('dbt_artifacts_exclude_compiled_sql', false) %}
                    '{{ compiled_code | replace("\\", "\\\\") | replace("'", "\\'") | replace("\n", "\\n") }}'
                {% else %}
                    null
                {% endif %}, {# compiled_sql #}
                {{ "'" ~ test.node.relation_name | replace("`", "") ~ "'" if test.node.relation_name else 'null' }} {# audit_table_name: set when the test stores failures; backticks removed #}
            )
            {%- if not loop.last %},{%- endif %}

        {%- endfor %}
        {% endset %}
        {{ test_execution_values }}
    {% else %} {{ return("") }}
    {% endif %}
{% endmacro -%}

{% macro postgres__get_test_executions_dml_sql(tests) -%}
    {% if tests != [] %}
        {% set test_execution_values %}
        {% for test in tests -%}
            (
                '{{ invocation_id }}', {# command_invocation_id #}
                '{{ test.node.unique_id }}', {# node_id #}
                '{{ run_started_at }}', {# run_started_at #}

                {% set config_full_refresh = test.node.config.full_refresh %}
                {% if config_full_refresh is none %}
                    {% set config_full_refresh = flags.FULL_REFRESH %}
                {% endif %}
                {{ config_full_refresh }}, {# was_full_refresh #}

                '{{ test.thread_id }}', {# thread_id #}
                '{{ test.status }}', {# status #}

                {% if test.timing != [] %}
                    {% for stage in test.timing if stage.name == "compile" %}
                        {% if loop.length == 0 %}
                            null, {# compile_started_at #}
                        {% else %}
                            '{{ stage.started_at }}', {# compile_started_at #}
                        {% endif %}
                    {% endfor %}

                    {% for stage in test.timing if stage.name == "execute" %}
                        {% if loop.length == 0 %}
                            null, {# query_completed_at #}
                        {% else %}
                            '{{ stage.completed_at }}', {# query_completed_at #}
                        {% endif %}
                    {% endfor %}
                {% else %}
                    null, {# compile_started_at #}
                    null, {# query_completed_at #}
                {% endif %}

                {{ test.execution_time }}, {# total_node_runtime #}
                null, {# rows_affected not available in Databricks #}
                {{ test.failures if test.failures is not none and test.failures != '' else 'null' }}, {# failures #}
                $${{ test.message  }}$$, {# message #}
                $${{ tojson(test.adapter_response) }}$$, {# adapter_response #}
                {#- dbt Core puts compiled SQL on the result's node; the Fusion engine puts it on the result. -#}
                {% set compiled_code = test.node.compiled_code or test.compiled_code %}
                {% if compiled_code and not var('dbt_artifacts_exclude_compiled_sql', false) %}
                    '{{ compiled_code | replace("'", "''") }}'
                {% else %}
                    null
                {% endif %}, {# compiled_sql #}
                {{ "'" ~ test.node.relation_name | replace("'", "''") ~ "'" if test.node.relation_name else 'null' }} {# audit_table_name: set when the test stores failures #}
            )
            {%- if not loop.last %},{%- endif %}

        {%- endfor %}
        {% endset %}
        {{ test_execution_values }}
    {% else %} {{ return("") }}
    {% endif %}
{% endmacro -%}

{% macro duckdb__get_test_executions_dml_sql(tests) -%}
    {{ dbt_artifacts.postgres__get_test_executions_dml_sql(tests) }}
{% endmacro -%}


{% macro snowflake__get_test_executions_dml_sql(tests) -%}
    {% if tests != [] %}
        {% set test_execution_values %}
        select
            {{ adapter.dispatch('column_identifier', 'dbt_artifacts')(1) }},
            {{ adapter.dispatch('column_identifier', 'dbt_artifacts')(2) }},
            {{ adapter.dispatch('column_identifier', 'dbt_artifacts')(3) }},
            {{ adapter.dispatch('column_identifier', 'dbt_artifacts')(4) }},
            {{ adapter.dispatch('column_identifier', 'dbt_artifacts')(5) }},
            {{ adapter.dispatch('column_identifier', 'dbt_artifacts')(6) }},
            {{ adapter.dispatch('column_identifier', 'dbt_artifacts')(7) }},
            {{ adapter.dispatch('column_identifier', 'dbt_artifacts')(8) }},
            {{ adapter.dispatch('column_identifier', 'dbt_artifacts')(9) }},
            {{ adapter.dispatch('column_identifier', 'dbt_artifacts')(10) }},
            {{ adapter.dispatch('column_identifier', 'dbt_artifacts')(11) }},
            {{ adapter.dispatch('column_identifier', 'dbt_artifacts')(12) }},
            {{ adapter.dispatch('parse_json', 'dbt_artifacts')(adapter.dispatch('column_identifier', 'dbt_artifacts')(13)) }},
            {{ adapter.dispatch('column_identifier', 'dbt_artifacts')(14) }},
            {{ adapter.dispatch('column_identifier', 'dbt_artifacts')(15) }}
        from values
        {% for test in tests -%}
            (
                '{{ invocation_id }}', {# command_invocation_id #}
                '{{ test.node.unique_id }}', {# node_id #}
                '{{ run_started_at }}', {# run_started_at #}

                {% set config_full_refresh = test.node.config.full_refresh %}
                {% if config_full_refresh is none %}
                    {% set config_full_refresh = flags.FULL_REFRESH %}
                {% endif %}
                '{{ config_full_refresh }}', {# was_full_refresh #}

                '{{ test.thread_id }}', {# thread_id #}
                '{{ test.status }}', {# status #}

                {% set compile_started_at = (test.timing | selectattr("name", "eq", "compile") | first | default({}))["started_at"] %}
                {% if compile_started_at %}'{{ compile_started_at }}'{% else %}null{% endif %}, {# compile_started_at #}
                {% set query_completed_at = (test.timing | selectattr("name", "eq", "execute") | first | default({}))["completed_at"] %}
                {% if query_completed_at %}'{{ query_completed_at }}'{% else %}null{% endif %}, {# query_completed_at #}

                {{ test.execution_time }}, {# total_node_runtime #}
                try_cast('{{ test.adapter_response.rows_affected }}' as int), {# rows_affected #}
                {{ test.failures if test.failures is not none and test.failures != '' else 'null' }}, {# failures #}
                '{{ test.message | replace("\\", "\\\\") | replace("'", "\\'") | replace('"', '\\"') }}', {# message #}
                '{{ tojson(test.adapter_response) | replace("\\", "\\\\") | replace("'", "\\'") | replace('"', '\\"') }}', {# adapter_response #}
                {#- dbt Core puts compiled SQL on the result's node; the Fusion engine puts it on the result. -#}
                {% set compiled_code = test.node.compiled_code or test.compiled_code %}
                {% if compiled_code and not var('dbt_artifacts_exclude_compiled_sql', false) %}
                    '{{ compiled_code | replace("\\", "\\\\") | replace("'", "\\'") | replace("\n", "\\n") }}'
                {% else %}
                    null
                {% endif %}, {# compiled_sql #}
                {{ "'" ~ test.node.relation_name | replace("\\", "\\\\") | replace("'", "\\'") ~ "'" if test.node.relation_name else 'null' }} {# audit_table_name: set when the test stores failures #}
            )
            {%- if not loop.last %},{%- endif %}
        {%- endfor %}
        {% endset %}
        {{ test_execution_values }}
    {% else %} {{ return("") }}
    {% endif %}
{% endmacro -%}

{% macro sqlserver__get_test_executions_dml_sql(tests) -%}
    {% if tests != [] %}
        {% set test_execution_values %}
        select
            "1", "2", "3", "4", "5", "6", "7", "8", "9", "10", "11", "12", "13", "14", "15"
        from ( values
        {% for test in tests -%}
            (
                '{{ invocation_id }}', {# command_invocation_id #}
                '{{ test.node.unique_id }}', {# node_id #}
                '{{ run_started_at }}', {# run_started_at #}

                {% set config_full_refresh = test.node.config.full_refresh %}
                {% if config_full_refresh is none %}
                    {% set config_full_refresh = flags.FULL_REFRESH %}
                {% endif %}
                '{{ config_full_refresh }}', {# was_full_refresh #}

                '{{ test.thread_id }}', {# thread_id #}
                '{{ test.status }}', {# status #}

                {% set compile_started_at = (model.timing | selectattr("name", "eq", "compile") | first | default({}))["started_at"] %}
                {% if compile_started_at %}'{{ compile_started_at }}'{% else %}null{% endif %}, {# compile_started_at #}
                {% set query_completed_at = (model.timing | selectattr("name", "eq", "execute") | first | default({}))["completed_at"] %}
                {% if query_completed_at %}'{{ query_completed_at }}'{% else %}null{% endif %}, {# query_completed_at #}

                {{ test.execution_time }}, {# total_node_runtime #}
                null, {# rows_affected not available in Databricks #}
                {{ test.failures if test.failures is not none and test.failures != '' else 'null' }}, {# failures #}
                '{{ test.message | replace("'", "''") }}', {# message #}
                '{{ tojson(test.adapter_response) | replace("'", "''") }}', {# adapter_response #}
                {#- dbt Core puts compiled SQL on the result's node; the Fusion engine puts it on the result. -#}
                {% set compiled_code = test.node.compiled_code or test.compiled_code %}
                {% if compiled_code and not var('dbt_artifacts_exclude_compiled_sql', false) %}
                    '{{ compiled_code | replace("'", "''") }}'
                {% else %}
                    null
                {% endif %}, {# compiled_sql #}
                {{ "'" ~ test.node.relation_name | replace("'", "''") ~ "'" if test.node.relation_name else 'null' }} {# audit_table_name: set when the test stores failures #}
            )
            {%- if not loop.last %},{%- endif %}
        {%- endfor %}

        ) AS v ("1", "2", "3", "4", "5", "6", "7", "8", "9", "10", "11", "12", "13", "14", "15")

        {% endset %}
        {{ test_execution_values }}
    {% else %} {{ return("") }}
    {% endif %}
{% endmacro -%}




{% macro trino__get_test_executions_dml_sql(tests) -%}
    {% if tests != [] %}
        {% set test_execution_values %}
        {% for test in tests -%}
            (
                '{{ invocation_id }}', {# command_invocation_id #}
                '{{ test.node.unique_id }}', {# node_id #}
                TIMESTAMP '{{ run_started_at }}', {# run_started_at #}

                {% set config_full_refresh = test.node.config.full_refresh %}
                {% if config_full_refresh is none %}
                    {% set config_full_refresh = flags.FULL_REFRESH %}
                {% endif %}
                
                {{ config_full_refresh }}, {# was_full_refresh #}
                '{{ test.thread_id }}', {# thread_id #}
                '{{ test.status }}', {# status #}
                
                {% set compile_started_at = (test.timing | selectattr("name", "eq", "compile") | first | default({}))["started_at"] %}
                {% if compile_started_at %}TIMESTAMP '{{ compile_started_at }}'{% else %}null{% endif %}, {# compile_started_at #}
                {% set query_completed_at = (test.timing | selectattr("name", "eq", "execute") | first | default({}))["completed_at"] %}
                {% if query_completed_at %}TIMESTAMP '{{ query_completed_at }}'{% else %}null{% endif %}, {# query_completed_at #}
                
                {{ test.execution_time }}, {# total_node_runtime #}

                {% if test.adapter_response.rows_affected is none or test.adapter_response.rows_affected is not defined %}
                    null
                {% else %}
                    {{ test.adapter_response.rows_affected }}
                {% endif %}
                , {# rows_affected #}

                {{ test.failures if test.failures is not none and test.failures != '' else 'null' }}, {# failures #}
                '{{ test.message | replace("'", "''") }}', {# message #}
                '{{ tojson(test.adapter_response) | replace("'", "''") }}', {# adapter_response #}
                {#- dbt Core puts compiled SQL on the result's node; the Fusion engine puts it on the result. -#}
                {% set compiled_code = test.node.compiled_code or test.compiled_code %}
                {% if compiled_code and not var('dbt_artifacts_exclude_compiled_sql', false) %}
                    '{{ compiled_code | replace("'", "''") }}'
                {% else %}
                    cast(null as varchar)
                {% endif %}, {# compiled_sql #}
                {{ "'" ~ test.node.relation_name | replace("'", "''") ~ "'" if test.node.relation_name else 'cast(null as varchar)' }} {# audit_table_name: set when the test stores failures #}
            )
            {%- if not loop.last %},{%- endif %}

        {%- endfor %}
        {% endset %}
        {{ test_execution_values }}
    {% else %}
        {{ return("") }}
    {% endif %}
{% endmacro -%}

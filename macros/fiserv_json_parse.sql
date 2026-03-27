{% macro fiserv_json_parse(payload_col, field_name, cast_type='STRING') %}
    {#-
      Standardized macro for parsing Fiserv payment processor JSON payloads.
      Handles Fiserv's nested structure and null-safe casting.

      Fiserv payloads nest fields under different keys depending on transaction type:
        - Authorization: payload:auth_data:<field>
        - Settlement:    payload:settlement_data:<field>
        - Top-level:     payload:<field>

      Usage:
        {{ fiserv_json_parse('raw_payload', 'transaction_amount', 'DECIMAL(18,2)') }}
      Generates:
        TRY_CAST(
          COALESCE(
            raw_payload:auth_data:transaction_amount::STRING,
            raw_payload:settlement_data:transaction_amount::STRING,
            raw_payload:transaction_amount::STRING
          ) AS DECIMAL(18,2)
        )
    -#}
    TRY_CAST(
        COALESCE(
            {{ payload_col }}:auth_data:{{ field_name }}::STRING,
            {{ payload_col }}:settlement_data:{{ field_name }}::STRING,
            {{ payload_col }}:{{ field_name }}::STRING
        ) AS {{ cast_type }}
    )
{% endmacro %}


{% macro safe_divide(numerator, denominator) %}
    {#-
      Null-safe division. Returns NULL instead of divide-by-zero error.
      Usage: {{ safe_divide('disputes_opened', 'total_transactions') }}
    -#}
    IFF({{ denominator }} = 0 OR {{ denominator }} IS NULL, NULL, {{ numerator }}::FLOAT / {{ denominator }}::FLOAT)
{% endmacro %}

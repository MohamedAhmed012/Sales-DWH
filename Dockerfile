FROM apache/airflow:3.1.3

RUN PYTHON_VERSION="$(python -c 'import sys; print(f"{sys.version_info.major}.{sys.version_info.minor}")')" && \
    pip install --no-cache-dir \
    "apache-airflow==3.1.3" \
    apache-airflow-providers-microsoft-mssql \
    --constraint "https://raw.githubusercontent.com/apache/airflow/constraints-3.1.3/constraints-${PYTHON_VERSION}.txt"

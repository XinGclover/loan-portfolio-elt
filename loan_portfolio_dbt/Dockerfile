FROM python:3.12-slim-bookworm

# Install Git and Microsoft ODBC Driver 18 for SQL Server.
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates curl git \
    && curl -fsSL https://packages.microsoft.com/config/debian/12/packages-microsoft-prod.deb \
        -o /tmp/packages-microsoft-prod.deb \
    && dpkg -i /tmp/packages-microsoft-prod.deb \
    && apt-get update \
    && ACCEPT_EULA=Y apt-get install -y --no-install-recommends \
        msodbcsql18 libgssapi-krb5-2 \
    && rm -rf /var/lib/apt/lists/* /tmp/packages-microsoft-prod.deb

# Install dbt and the Python package used by the pyodbc backend.
RUN python -m pip install --no-cache-dir \
    dbt-core==1.12.7 \
    dbt-sqlserver==1.12.3 \
    pyodbc

WORKDIR /app

# Copy the dbt project and its environment-variable-based profile.
COPY . .
ENV DBT_PROFILES_DIR=/app

# Install dbt packages if the project declares any.
RUN if [ -f packages.yml ] || [ -f dependencies.yml ]; then dbt deps; fi

ENTRYPOINT ["dbt"]
CMD ["build"]
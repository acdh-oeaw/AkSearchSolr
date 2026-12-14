FROM solr:9.8.1
USER root
RUN apt-get update && apt-get install -y --no-install-recommends git openjdk-17-jdk-headless && rm -rf /var/lib/apt/lists/*
RUN git clone --depth 1 --branch v11.0.4 https://github.com/vufind-org/vufind.git /opt/vufind && \
    test "$(git -C /opt/vufind rev-parse HEAD)" = fbe428dd801e28048aefb9542eeee64faf97d794 && \
    ln -s /opt/solr /opt/vufind/solr/vendor
COPY init_solr.sh /docker-entrypoint-initdb.d/init_solr.sh
COPY vufind /opt/vufind
COPY local /opt/local
RUN cp /opt/vufind/import/solrmarc_core*.jar /opt/vufind/import/lib/marc4j*.jar /opt/vufind/solr/vufind/jars/ && \
    mkdir /opt/harvest && \
    chown -R solr:solr /opt/vufind /opt/harvest /opt/local
ENV JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64 VUFIND_LOCAL_DIR=/opt/local SOLRJ_DIR=/opt/vufind/.solrj SOLR_JAVA_MEM="-Xms2g -Xmx2g" SOLR_OPTS="-Dsolr.config.lib.enabled=true"
USER solr

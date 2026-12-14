FROM solr:8.11.4
USER root
RUN apt update &&\
    apt install -y git default-jdk-headless vim &&\
    apt clean
RUN git clone --depth 1 -b v10.1.1 https://github.com/vufind-org/vufind.git /opt/vufind &&\
    ln -s /opt/solr /opt/vufind/solr/vendor &&\
    # Keep the MARC libraries alongside the core configs in SOLR_HOME.
    cp /opt/vufind/import/solrmarc_core*.jar /opt/vufind/import/lib/marc4j*.jar /opt/vufind/solr/vufind/jars/ &&\
    sed -i -e 's@<luceneMatchVersion>9.9</luceneMatchVersion>@<luceneMatchVersion>8.11</luceneMatchVersion>@' /opt/vufind/solr/vufind/*/conf/solrconfig.xml &&\
    sed -i -e '/<lib.*import/d' \
        -e 's@../../vendor/modules/analysis-extras/lib@/opt/solr/contrib/analysis-extras/lib@' \
        -e '/<lib.*analysis-extras\/lib/a\    <lib dir="/opt/solr/contrib/analysis-extras/lucene-libs" regex=".*\.jar" />' /opt/vufind/solr/vufind/biblio/conf/solrconfig.xml &&\
    # to avoid issues with the cluster storage \
    sed -i -e 's@<indexConfig>$@<indexConfig>\n    <lockType>single</lockType>\n@g' /opt/vufind/solr/vufind/biblio/conf/solrconfig.xml &&\
    sed -i -e 's@:8080/solr/@:8983/solr/@g' /opt/vufind/import/*properties &&\
    sed -i -e 's@^RUN_CMD="[$]JAVA @RUN_CMD="$JAVA $GC_TUNE @g' /opt/vufind/import-marc.sh
COPY init_solr.sh /docker-entrypoint-initdb.d/init_solr.sh
COPY vufind /opt/vufind
COPY local /opt/local
RUN mkdir /opt/harvest &&\
    chown -R $SOLR_USER /opt/vufind /opt/harvest /opt/local /opt/solr*
ENV VUFIND_LOCAL_DIR=/opt/local JAVA_HOME=/usr/lib/jvm/java-11-openjdk-amd64 SOLR_JAVA_MEM='-Xms2g' OOM=script GC_TUNE='-XX:+UnlockExperimentalVMOptions -XX:+UseContainerSupport -XX:MaxRAMFraction=1 -XX:+UseShenandoahGC -XX:ShenandoahGCHeuristics=compact -XX:+UseStringDeduplication'
# Solr 8 keeps ICU under contrib and its SolrJ client requires ZooKeeper.
RUN sed -i -e 's@vendor/modules/analysis-extras@vendor/contrib/analysis-extras@g' \
    -e 's@/http\*\.jar@& /opt/solr/server/solr-webapp/webapp/WEB-INF/lib/zookeeper*.jar@' /opt/vufind/import-marc.sh
USER $SOLR_USER

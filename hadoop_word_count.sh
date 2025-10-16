#!/bin/bash

export HADOOP_HOME=/opt/hadoop

# Format the HDFS namenode
docker-compose run namenode hdfs namenode -format

# Start the cluster
docker-compose up -d

# --- Wait for Namenode to be ready ---
echo "Waiting for Namenode to accept connections on port 8020..."
MAX_RETRIES=30
RETRY_DELAY=2
SUCCESS=0

for i in $(seq 1 $MAX_RETRIES); do
    if docker-compose exec namenode hdfs dfs -ls / >/dev/null 2>&1; then
        echo "✅ Namenode is ready."
        SUCCESS=1
        break
    else
        echo "⏳ Attempt $i: Namenode not ready yet. Retrying in $RETRY_DELAY seconds..."
        sleep $RETRY_DELAY
    fi
done

if [ "$SUCCESS" -ne 1 ]; then
    echo "❌ ERROR: Namenode did not become ready in time. Exiting."
    docker-compose down
    exit 1
fi

# Continue with job setup
docker-compose exec namenode hdfs dfs -mkdir -p /user/joe/wordcount/input

docker-compose exec namenode hdfs dfs -put /data/file01 /user/joe/wordcount/input/file01
docker-compose exec namenode hdfs dfs -put /data/file02 /user/joe/wordcount/input/file02

# Run WordCount job
docker-compose exec namenode hadoop jar /data/wc.jar WordCount /user/joe/wordcount/input /user/joe/wordcount/output

# Show result
docker-compose exec namenode hdfs dfs -cat /user/joe/wordcount/output/part-r-00000

# Tear down
docker-compose down

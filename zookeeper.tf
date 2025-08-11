#---------------------------------------------------------------
# Advanced ZooKeeper Installation for ClickHouse
# Based on Zookeeper.md and complete YAML content from ./zookeeper folder
# Using all YAML files: 01-service-client-access.yaml, 02-headless-service.yaml, 
# 03-pod-disruption-budget.yaml, 05-stateful-set-persistent-volume.yaml
#---------------------------------------------------------------

# ZooKeeper namespace
resource "kubernetes_namespace" "zookeeper" {
  count = var.enable_zookeeper ? 1 : 0
  
  metadata {
    name = var.zookeeper_namespace
    labels = {
      name = var.zookeeper_namespace
      app  = "zookeeper"
    }
  }

  depends_on = [module.eks]
}

# 01-service-client-access.yaml - Complete content
# Setup Service to provide access to Zookeeper for clients
resource "kubectl_manifest" "zookeeper_client_service" {
  count = var.enable_zookeeper ? 1 : 0
  yaml_body = <<-YAML
apiVersion: v1
kind: Service
metadata:
  # DNS would be like zookeeper.${var.zookeeper_namespace}
  name: zookeeper
  namespace: ${var.zookeeper_namespace}
  labels:
    app: zookeeper
spec:
  ports:
    - port: 2181
      name: client
    - port: 7000
      name: prometheus
  selector:
    app: zookeeper
    what: node
YAML

  depends_on = [
    module.eks,
    kubernetes_namespace.zookeeper
  ]
}

# 02-headless-service.yaml - Complete content
# Setup Headless Service for StatefulSet
resource "kubectl_manifest" "zookeeper_headless_service" {
  count = var.enable_zookeeper ? 1 : 0
  yaml_body = <<-YAML
apiVersion: v1
kind: Service
metadata:
  # DNS would be like zookeeper-0.zookeepers.${var.zookeeper_namespace}
  name: zookeepers
  namespace: ${var.zookeeper_namespace}
  labels:
    app: zookeeper
spec:
  ports:
    - port: 2888
      name: server
    - port: 3888
      name: leader-election
  clusterIP: None
  selector:
    app: zookeeper
    what: node
YAML

  depends_on = [
    module.eks,
    kubernetes_namespace.zookeeper
  ]
}

# 03-pod-disruption-budget.yaml - Complete content
# Setup max number of unavailable pods in StatefulSet
resource "kubectl_manifest" "zookeeper_pod_disruption_budget" {
  count = var.enable_zookeeper ? 1 : 0
  yaml_body = <<-YAML
apiVersion: policy/v1
kind: PodDisruptionBudget
metadata:
  name: zookeeper-pod-disruption-budget
  namespace: ${var.zookeeper_namespace}
spec:
  selector:
    matchLabels:
      app: zookeeper
  maxUnavailable: 1
YAML

  depends_on = [
    module.eks,
    kubernetes_namespace.zookeeper
  ]
}

# 05-stateful-set-persistent-volume.yaml - Complete content with Karpenter integration
# Setup Zookeeper StatefulSet with all advanced configurations
resource "kubectl_manifest" "zookeeper_statefulset" {
  count = var.enable_zookeeper ? 1 : 0
  yaml_body = <<-YAML
apiVersion: apps/v1
kind: StatefulSet
metadata:
  # nodes would be named as zookeeper-0, zookeeper-1, zookeeper-2
  name: zookeeper
  namespace: ${var.zookeeper_namespace}
spec:
  selector:
    matchLabels:
      app: zookeeper
  serviceName: zookeepers
  replicas: ${var.zookeeper_replicas}
  updateStrategy:
    type: RollingUpdate
  podManagementPolicy: Parallel
  template:
    metadata:
      labels:
        app: zookeeper
        what: node
      annotations:
        prometheus.io/port: '7000'
        prometheus.io/scrape: 'true'
    spec:
      # Use dedicated ZooKeeper Karpenter node pool for optimal placement
      nodeSelector:
        type: karpenter
        provisioner: zookeeper-graviton
        workload: zookeeper
      affinity:
        podAntiAffinity:
          requiredDuringSchedulingIgnoredDuringExecution:
            - labelSelector:
                matchExpressions:
                  - key: "app"
                    operator: In
                    values:
                      - zookeeper
              topologyKey: "kubernetes.io/hostname"
      containers:
        - name: kubernetes-zookeeper
          imagePullPolicy: IfNotPresent
          image: "${var.zookeeper_image}"
          resources:
            requests:
              memory: "${var.zookeeper_memory_request}"
              cpu: "${var.zookeeper_cpu_request}"
            limits:
              memory: "${var.zookeeper_memory_limit}"
              cpu: "${var.zookeeper_cpu_limit}"
          ports:
            - containerPort: 2181
              name: client
            - containerPort: 2888
              name: server
            - containerPort: 3888
              name: leader-election
            - containerPort: 7000
              name: prometheus
# See those links for proper startup settings:
# https://github.com/kow3ns/kubernetes-zookeeper/blob/master/docker/scripts/start-zookeeper
# https://clickhouse.yandex/docs/en/operations/tips/#zookeeper
# https://github.com/ClickHouse/ClickHouse/issues/11781
          command:
            - bash
            - -x
            - -c
            - |
              SERVERS=${var.zookeeper_replicas} &&
              HOST=`hostname -s` &&
              DOMAIN=`hostname -d` &&
              CLIENT_PORT=2181 &&
              SERVER_PORT=2888 &&
              ELECTION_PORT=3888 &&
              PROMETHEUS_PORT=7000 &&
              ZOO_DATA_DIR=/var/lib/zookeeper/data &&
              ZOO_DATA_LOG_DIR=/var/lib/zookeeper/datalog &&
              {
                echo "clientPort=$${CLIENT_PORT}"
                echo 'tickTime=2000'
                echo 'initLimit=300'
                echo 'syncLimit=10'
                echo 'maxClientCnxns=2000'
                echo 'maxTimeToWaitForEpoch=2000'
                echo 'maxSessionTimeout=60000000'
                echo "dataDir=$${ZOO_DATA_DIR}"
                echo "dataLogDir=$${ZOO_DATA_LOG_DIR}"
                echo 'autopurge.snapRetainCount=10'
                echo 'autopurge.purgeInterval=1'
                echo 'preAllocSize=131072'
                echo 'snapCount=3000000'
                echo 'leaderServes=yes'
                echo 'standaloneEnabled=false'
                echo '4lw.commands.whitelist=*'
                echo 'metricsProvider.className=org.apache.zookeeper.metrics.prometheus.PrometheusMetricsProvider'
                echo "metricsProvider.httpPort=$${PROMETHEUS_PORT}"
                echo "zookeeper.skipACL=true"
              } > /conf/zoo.cfg &&
              {
                echo "zookeeper.root.logger=CONSOLE"
                echo "zookeeper.console.threshold=INFO"
                echo "log4j.rootLogger=\$${zookeeper.root.logger}"
                echo "log4j.appender.CONSOLE=org.apache.log4j.ConsoleAppender"
                echo "log4j.appender.CONSOLE.Threshold=\$${zookeeper.console.threshold}"
                echo "log4j.appender.CONSOLE.layout=org.apache.log4j.PatternLayout"
                echo "log4j.appender.CONSOLE.layout.ConversionPattern=%d{ISO8601} [myid:%X{myid}] - %-5p [%t:%C{1}@%L] - %m%n"
              } > /conf/log4j.properties &&
              echo 'JVMFLAGS="-Xms${var.zookeeper_heap_size} -Xmx${var.zookeeper_max_heap_size} -XX:ActiveProcessorCount=8 -XX:+AlwaysPreTouch -Djute.maxbuffer=8388608 -XX:MaxGCPauseMillis=50"' > /conf/java.env &&
              if [[ $$HOST =~ (.*)-([0-9]+)$$ ]]; then
                  NAME=$${BASH_REMATCH[1]}
                  ORD=$${BASH_REMATCH[2]}
              else
                  echo "Failed to parse name and ordinal of Pod"
                  exit 1
              fi &&
              mkdir -p $${ZOO_DATA_DIR} &&
              mkdir -p $${ZOO_DATA_LOG_DIR} &&
              export MY_ID=$$((ORD+1)) &&
              echo $$MY_ID > $$ZOO_DATA_DIR/myid &&
              for (( i=1; i<=$$SERVERS; i++ )); do
                  echo "server.$$i=$$NAME-$$((i-1)).$$DOMAIN:$$SERVER_PORT:$$ELECTION_PORT" >> /conf/zoo.cfg;
              done &&
              if [[ $$SERVERS -eq 1 ]]; then
                  echo "group.1=1" >> /conf/zoo.cfg;
              else
                  echo "group.1=1:2:3" >> /conf/zoo.cfg;
              fi &&
              chown -Rv zookeeper "$$ZOO_DATA_DIR" "$$ZOO_DATA_LOG_DIR" "$$ZOO_LOG_DIR" "$$ZOO_CONF_DIR" &&
              zkServer.sh start-foreground
          readinessProbe:
            exec:
              command:
                - bash
                - -c
                - "OK=$$(echo ruok | nc 127.0.0.1 2181); if [[ \"$$OK\" == \"imok\" ]]; then exit 0; else exit 1; fi"
            initialDelaySeconds: 15
            periodSeconds: 10
            timeoutSeconds: 5
          livenessProbe:
            exec:
              command:
                - bash
                - -c
                - "OK=$$(echo ruok | nc 127.0.0.1 2181); if [[ \"$$OK\" == \"imok\" ]]; then exit 0; else exit 1; fi"
            initialDelaySeconds: 10
            timeoutSeconds: 5
          volumeMounts:
            - name: datadir-volume
              mountPath: /var/lib/zookeeper
      # Run as a non-privileged user
      securityContext:
        runAsUser: 1000
        fsGroup: 1000
  ## Mount either emptyDir via volume or PV of 'storageclass-zookeeper' storageClass
  ## Uncomment what is required
  #      volumes:
  #      - name: datadir-volume
  #        emptyDir:
  #          medium: "" #accepted values:  empty str (means node's default medium) or Memory
  #          sizeLimit: 1Gi
  ## Mount either emptyDir via volume or PV of 'storageclass-zookeeper' storageClass
  ## Uncomment what is required
  volumeClaimTemplates:
    - metadata:
        name: datadir-volume
      spec:
        accessModes:
          - ReadWriteOnce
        resources:
          requests:
            storage: ${var.zookeeper_storage_size}
## storageClassName has to be coordinated with k8s admin and has to be created as a `kind: StorageClass` resource
## In case no storageClassName specified at all - means use default storageClassName
## In case storageClassName specified as empty value "" - means do dot use dynamic provisioning
        storageClassName: ${var.zookeeper_storage_class_name}
YAML

  depends_on = [
    module.eks,
    kubernetes_namespace.zookeeper,
    kubectl_manifest.zookeeper_client_service,
    kubectl_manifest.zookeeper_headless_service,
    kubectl_manifest.zookeeper_pod_disruption_budget
  ]
}

# ZooKeeper Service Monitor for Prometheus (optional)
resource "kubectl_manifest" "zookeeper_service_monitor" {
  count = var.enable_zookeeper && var.enable_zookeeper_monitoring ? 1 : 0
  yaml_body = <<-YAML
apiVersion: monitoring.coreos.com/v1
kind: ServiceMonitor
metadata:
  name: zookeeper-metrics
  namespace: ${var.zookeeper_namespace}
  labels:
    app: zookeeper
spec:
  selector:
    matchLabels:
      app: zookeeper
  endpoints:
  - port: prometheus
    interval: 30s
    path: /metrics
YAML

  depends_on = [
    kubectl_manifest.zookeeper_statefulset
  ]
}

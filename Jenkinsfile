pipeline {
    agent any

    options {
        skipDefaultCheckout(true)
        disableConcurrentBuilds()
        timestamps()
    }

    environment {
        IMAGE = 'bhumika2828/ecommerce-app'
        NEXUS_URL = 'http://10.90.1.107:8081/repository/task9-maven-snapshots/'
    }

    stages {
        stage('Git Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Maven Build and Test') {
            steps {
                sh 'mvn -B clean verify'
            }
        }

        stage('SonarQube Analysis') {
            steps {
                withSonarQubeEnv('SonarQube') {
                    sh 'mvn -B sonar:sonar -Dsonar.projectKey=ecommerce-app -Dsonar.qualitygate.wait=true'
                }
            }
        }

        stage('Publish to Nexus') {
            steps {
                withCredentials([usernamePassword(
                    credentialsId: 'nexus-credentials',
                    usernameVariable: 'NEXUS_USER',
                    passwordVariable: 'NEXUS_PASS'
                )]) {
                    sh '''
                        set +x
                        SETTINGS=$(mktemp)
                        trap 'rm -f "$SETTINGS"' EXIT
                        python3 - "$SETTINGS" <<'PYTHON'
import os, sys
import xml.etree.ElementTree as ET
root = ET.Element("settings")
server = ET.SubElement(ET.SubElement(root, "servers"), "server")
for key, value in [("id", "task9"), ("username", os.environ["NEXUS_USER"]), ("password", os.environ["NEXUS_PASS"])]:
    ET.SubElement(server, key).text = value
ET.ElementTree(root).write(sys.argv[1], encoding="utf-8", xml_declaration=True)
PYTHON
                        mvn -B -s "$SETTINGS" -DskipTests package \
                          org.apache.maven.plugins:maven-deploy-plugin:3.1.4:deploy \
                          -DaltDeploymentRepository="task9::$NEXUS_URL"
                    '''
                }
            }
        }

        stage('Docker Build') {
            steps {
                sh 'docker build -t "$IMAGE:$BUILD_NUMBER" .'
            }
        }

        stage('Trivy Scan') {
            steps {
                sh '''
                    trivy image --scanners vuln --severity HIGH,CRITICAL \
                      --format table --exit-code 1 "$IMAGE:$BUILD_NUMBER"
                '''
            }
        }

        stage('Docker Hub Push') {
            steps {
                withCredentials([usernamePassword(
                    credentialsId: 'dockerhub-credentials',
                    usernameVariable: 'DOCKER_USER',
                    passwordVariable: 'DOCKER_PASS'
                )]) {
                    sh '''
                        set +x
                        export DOCKER_CONFIG=$(mktemp -d)
                        trap 'rm -rf "$DOCKER_CONFIG"' EXIT
                        printf '%s' "$DOCKER_PASS" | docker login -u "$DOCKER_USER" --password-stdin
                        docker push "$IMAGE:$BUILD_NUMBER"
                    '''
                }
            }
        }
    }

    post {
        always {
            junit testResults: 'target/surefire-reports/*.xml', allowEmptyResults: true
        }
    }
}

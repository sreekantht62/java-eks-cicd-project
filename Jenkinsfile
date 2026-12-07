pipeline {
    agent any

    options {
        timestamps()
        disableConcurrentBuilds()
    }

    environment {
        AWS_REGION       = 'us-east-1'
        ECR_REPOSITORY   = 'java-eks-app'
        EKS_CLUSTER      = 'java-eks-cluster'
        K8S_NAMESPACE    = 'default'
        SONAR_PROJECT_KEY = 'java-eks-app'
    }

    stages {
        stage('1. Git Checkout') {
            steps {
                checkout scm
                script {
                    env.GIT_COMMIT_SHORT = sh(
                        script: 'git rev-parse --short=8 HEAD',
                        returnStdout: true
                    ).trim()
                    echo "Checked out commit ${env.GIT_COMMIT_SHORT}"
                }
            }
        }

        stage('2. Build and Unit Test') {
            steps {
                sh 'mvn -B clean verify'
            }
        }

        stage('3. Artifact Generation') {
            steps {
                sh 'test -f target/java-eks-app.jar && ls -lh target/java-eks-app.jar'
                archiveArtifacts artifacts: 'target/java-eks-app.jar', fingerprint: true
            }
        }

        
stage('4. SonarQube Analysis') {
    steps {
        withSonarQubeEnv(
            installationName: 'SonarQube',
            credentialsId: 'sonar-token'
        ) {
            sh '''
                set +x

                if [ -z "$SONAR_AUTH_TOKEN" ]; then
                    echo "ERROR: SonarQube token was not injected by Jenkins"
                    exit 1
                fi

                export SONAR_TOKEN="$SONAR_AUTH_TOKEN"

                mvn -B \
                org.sonarsource.scanner.maven:sonar-maven-plugin:5.9.0.7382:sonar \
                -Dsonar.projectKey=java-eks-app \
                -Dsonar.projectName="Java EKS Demo App"
            '''
        }
    }
}


        stage('4a. SonarQube Quality Gate') {
            steps {
                timeout(time: 10, unit: 'MINUTES') {
                    waitForQualityGate abortPipeline: true
                }
            }
        }

        stage('5. Docker Build') {
            steps {
                script {
                    env.AWS_ACCOUNT_ID = sh(
                        script: 'aws sts get-caller-identity --query Account --output text',
                        returnStdout: true
                    ).trim()
                    env.ECR_REGISTRY = "${env.AWS_ACCOUNT_ID}.dkr.ecr.${env.AWS_REGION}.amazonaws.com"
                    env.IMAGE_TAG = "${env.BUILD_NUMBER}-${env.GIT_COMMIT_SHORT}"
                    env.IMAGE_URI = "${env.ECR_REGISTRY}/${env.ECR_REPOSITORY}:${env.IMAGE_TAG}"
                }
                sh 'docker build --pull -t "$IMAGE_URI" .'
            }
        }

        stage('6. Trivy Image Scan') {
            steps {
                // Fail the pipeline when an unfixed or fixed HIGH/CRITICAL issue is found.
                sh '''
                    trivy image --no-progress \\
                      --ignore-unfixed \\
                      --severity HIGH,CRITICAL \\
                      --exit-code 1 \\
                      "$IMAGE_URI"
                '''
            }
        }

        stage('7. Push Image to ECR') {
            steps {
                sh '''
                    aws ecr get-login-password --region "$AWS_REGION" \\
                      | docker login --username AWS --password-stdin "$ECR_REGISTRY"
                    docker push "$IMAGE_URI"
                '''
            }
        }

        stage('8. Deploy to EKS') {
            steps {
                sh '''
                    aws eks update-kubeconfig --region "$AWS_REGION" --name "$EKS_CLUSTER"

                    # Render the Kubernetes manifest with the exact immutable image tag.
                    sed "s|IMAGE_PLACEHOLDER|$IMAGE_URI|g" k8s/deployment.yaml \
                      | kubectl apply -n "$K8S_NAMESPACE" -f -
                    kubectl apply -n "$K8S_NAMESPACE" -f k8s/service.yaml

                    kubectl rollout status deployment/java-eks-app \\
                      -n "$K8S_NAMESPACE" --timeout=240s
                    kubectl get deployments,pods,services \\
                      -n "$K8S_NAMESPACE" -o wide
                '''
            }
        }
    }

    post {
        always {
            junit allowEmptyResults: true, testResults: 'target/surefire-reports/*.xml'
        }
        success {
            echo "Deployment completed. Image: ${env.IMAGE_URI}"
        }
        failure {
            echo 'Pipeline failed. Open the first failed stage and inspect its Console Output.'
        }
    }
}

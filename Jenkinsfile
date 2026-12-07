pipeline {
 agent any
 stages {
  stage('Build') { steps { sh 'mvn package -DskipTests' } }
  stage('Docker Build') { steps { sh 'docker build -t java-app:latest .' } }
  stage('Deploy to EKS') { steps { sh 'aws eks update-kubeconfig --region us-east-1 --name java-eks-cluster && kubectl apply -f deployment.yaml' } }
 }
}

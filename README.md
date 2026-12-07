# Java EKS CI/CD demo

A small Java 21 HTTP application intended for a learning lab that deploys through:

GitHub -> Jenkins -> Maven/JAR -> SonarQube -> Docker -> Trivy -> Amazon ECR -> Amazon EKS

## Application endpoints

- `GET /` returns `Hello from Java on Amazon EKS!`
- `GET /health` returns `OK` and is used by Kubernetes readiness/liveness probes.
- Default listen port: `8080` (override with the `PORT` environment variable).

## Build locally

```bash
mvn -B clean verify
java -jar target/java-eks-app.jar
```

Then test:

```bash
curl http://localhost:8080/
curl http://localhost:8080/health
```

## Docker build locally

```bash
mvn -B clean package
docker build -t java-eks-app:local .
docker run --rm -p 8080:8080 java-eks-app:local
```

## Before running the Jenkinsfile

1. Create an ECR repository named `java-eks-app` in `us-east-1`.
2. Create an EKS cluster named `java-eks-cluster` in `us-east-1`, with a managed node group.
3. Attach an EC2 instance profile to the Jenkins EC2 instance. It needs ECR push permissions and `eks:DescribeCluster`.
4. Add that EC2 role as an EKS access entry and associate `AmazonEKSAdminPolicy` with namespace scope `default` (lab-only scope).
5. Install Java 21, Maven, Docker Engine, AWS CLI v2, kubectl, and Trivy on the Jenkins EC2 host.
6. Add the **SonarQube Scanner for Jenkins** plugin. In **Manage Jenkins -> System**, configure a SonarQube server named exactly `SonarQube`, and associate a Secret text credential containing its token.
7. Start SonarQube with Docker host alias `host.docker.internal` (shown in the guide). In SonarQube, create a webhook to `http://host.docker.internal:8080/sonarqube-webhook/` (the trailing slash is required).
8. Ensure the Jenkins Linux service account can run `docker`, `aws`, `kubectl`, `mvn`, and `trivy` commands.
9. Create a Jenkins Pipeline job using **Pipeline script from SCM**, point it to your GitHub repository, branch `*/main`, and script path `Jenkinsfile`.

The Jenkinsfile assumes the Jenkins agent is the same Ubuntu EC2 host on which these command-line tools are installed.

## Image security gate

The Trivy stage is configured to fail on HIGH or CRITICAL vulnerabilities after ignoring unfixed findings. A scan can legitimately stop the pipeline. Inspect the report and update the base image or dependencies rather than blindly bypassing the gate. For a first smoke test only, you can temporarily change `--exit-code 1` to `--exit-code 0`, then restore the blocking gate.

## Cleanup

When finished practicing, delete the EKS cluster and its node group, the Kubernetes Service/LoadBalancer, and the Jenkins/SonarQube EC2 lab resources when no longer needed. ECR images and repositories, EBS volumes, and public IP allocations can remain billable if left behind.

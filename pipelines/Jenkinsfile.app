pipeline {
    agent any

    // Values come from `terraform output` in terraform/environments/dev
    parameters {
        string(name: 'ACR_NAME', defaultValue: 'acrwebappdev12345', description: 'terraform output acr_login_server, without .azurecr.io')
        string(name: 'RESOURCE_GROUP', defaultValue: 'rg-webapp-dev', description: 'terraform output resource_group')
        string(name: 'AKS_CLUSTER', defaultValue: 'aks-webapp-dev', description: 'terraform output aks_cluster_name')
    }

    environment {
        ACR_NAME         = "${params.ACR_NAME}"
        ACR_LOGIN_SERVER = "${params.ACR_NAME}.azurecr.io"
        IMAGE_NAME       = 'devops-app'
        IMAGE_TAG        = "${BUILD_NUMBER}"
        RESOURCE_GROUP   = "${params.RESOURCE_GROUP}"
        AKS_CLUSTER      = "${params.AKS_CLUSTER}"
        NAMESPACE        = 'devops-app'
        RELEASE_NAME     = 'devops-app'
    }

    options {
        buildDiscarder(logRotator(numToKeepStr: '10'))
        timeout(time: 30, unit: 'MINUTES')
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Unit Test') {
            steps {
                dir('app') {
                    sh 'npm ci && npm test'
                }
            }
        }

        stage('Docker Build') {
            steps {
                sh 'docker build -t $ACR_LOGIN_SERVER/$IMAGE_NAME:$IMAGE_TAG .'
            }
        }

        stage('Image Security Scan') {
            steps {
                // Fail the build on CRITICAL vulnerabilities that already have a fix available
                sh '''
                    trivy image --no-progress --severity HIGH,CRITICAL --exit-code 0 $ACR_LOGIN_SERVER/$IMAGE_NAME:$IMAGE_TAG
                    trivy image --no-progress --severity CRITICAL --ignore-unfixed --exit-code 1 $ACR_LOGIN_SERVER/$IMAGE_NAME:$IMAGE_TAG
                '''
            }
        }

        stage('Azure Login') {
            steps {
                // Jenkins credential of type "Azure Service Principal" with ID "azure-sp"
                withCredentials([azureServicePrincipal('azure-sp')]) {
                    sh '''
                        az login --service-principal -u $AZURE_CLIENT_ID -p $AZURE_CLIENT_SECRET --tenant $AZURE_TENANT_ID
                        az account set --subscription $AZURE_SUBSCRIPTION_ID
                    '''
                }
            }
        }

        stage('Push to ACR') {
            steps {
                sh '''
                    az acr login --name $ACR_NAME
                    docker push $ACR_LOGIN_SERVER/$IMAGE_NAME:$IMAGE_TAG
                '''
            }
        }

        stage('Deploy to AKS with Helm') {
            steps {
                sh '''
                    az aks get-credentials --resource-group $RESOURCE_GROUP --name $AKS_CLUSTER --overwrite-existing
                    helm upgrade --install $RELEASE_NAME helm/devops-app \
                        --namespace $NAMESPACE --create-namespace \
                        --set image.repository=$ACR_LOGIN_SERVER/$IMAGE_NAME \
                        --set image.tag=$IMAGE_TAG \
                        --wait --timeout 5m
                '''
            }
        }

        stage('Smoke Test') {
            steps {
                sh '''
                    kubectl rollout status deployment/$RELEASE_NAME -n $NAMESPACE --timeout=120s
                    kubectl get pods,svc -n $NAMESPACE
                '''
            }
        }
    }

    post {
        success {
            echo "Deployed $IMAGE_NAME:$IMAGE_TAG to AKS"
        }
        failure {
            echo "Pipeline failed. To roll back: helm rollback $RELEASE_NAME -n $NAMESPACE"
        }
        always {
            sh 'docker image prune -f || true'
        }
    }
}

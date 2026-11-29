
pipeline {
    agent any

    parameters {
        choice(
            name: 'DEPLOY_ENV',
            choices: ['dev', 'uat', 'prod'],
            description: 'Select environment to deploy'
        )
    }

    environment {
        AWS_REGION = 'ap-south-1'
        AWS_DEFAULT_REGION = 'ap-south-1'
        AWS_ACCOUNT_ID = '857909159927'

        // Same DB password secret for DEV, UAT and PROD
        DB_SECRET_ARN = 'arn:aws:secretsmanager:ap-south-1:857909159927:secret:ecommerce/dev/db-password-pXjgV6'

        DB_NAME = 'ecommerce'
        DB_USER = 'dbadmin'
        DB_PORT = '5432'
    }

    stages {

        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Configure Environment') {
            steps {
                script {
                    def configs = [
                        dev: [
                            vpc: 'vpc-0a2e7c1e2f8196027',
                            subnets: 'subnet-015b52241ae904f4b,subnet-057cc409896908e6c'
                        ],
                        uat: [
                            vpc: 'vpc-0613cb542b3e82d7c',
                            subnets: 'subnet-04b2571f7aeac379f,subnet-0e804507c1d182cf4'
                        ],
                        prod: [
                            vpc: 'vpc-01a74d9f51c957bd8',
                            subnets: 'subnet-0c13905bb04ea9ea2,subnet-0a39faa5c4c03d442'
                        ]
                    ]

                    def selected = params.DEPLOY_ENV
                    def config = configs[selected]

                    env.DEPLOY_ENV = selected
                    env.VPC_ID = config.vpc
                    env.APP_SUBNETS = config.subnets

                    env.ECS_CLUSTER = "ecommerce-${selected}-cluster"

                    env.BACKEND_REPO = "ecommerce-${selected}-backend"
                    env.FRONTEND_REPO = "ecommerce-${selected}-frontend"

                    env.BACKEND_SERVICE = "ecommerce-${selected}-backend-service"
                    env.FRONTEND_SERVICE = "ecommerce-${selected}-frontend-service"

                    env.BACKEND_TASK_FAMILY = "ecommerce-${selected}-backend"
                    env.FRONTEND_TASK_FAMILY = "ecommerce-${selected}-frontend"

                    env.BACKEND_SG_NAME = "ecommerce-${selected}-backend-sg"
                    env.FRONTEND_SG_NAME = "ecommerce-${selected}-frontend-sg"

                    env.BACKEND_TG_NAME = "ecommerce-${selected}-backend-tg"
                    env.FRONTEND_TG_NAME = "ecommerce-${selected}-frontend-tg"

                    env.BACKEND_LOG_GROUP = "/ecs/ecommerce-${selected}-backend"
                    env.FRONTEND_LOG_GROUP = "/ecs/ecommerce-${selected}-frontend"

                    env.EXECUTION_ROLE_ARN =
                        "arn:aws:iam::${env.AWS_ACCOUNT_ID}:role/ecommerce-${selected}-ecs-execution-role"

                    env.TASK_ROLE_ARN =
                        "arn:aws:iam::${env.AWS_ACCOUNT_ID}:role/ecommerce-${selected}-ecs-task-role"

                    env.DB_INSTANCE_ID = "ecommerce-${selected}-postgres"

                    env.DB_HOST = sh(
                        script: """
                            aws rds describe-db-instances \
                              --db-instance-identifier ${env.DB_INSTANCE_ID} \
                              --query 'DBInstances[0].Endpoint.Address' \
                              --output text
                        """,
                        returnStdout: true
                    ).trim()

                    if (!env.DB_HOST || env.DB_HOST == 'None') {
                        error("Could not find RDS endpoint for ${selected}")
                    }

                    echo "Environment: ${env.DEPLOY_ENV}"
                    echo "VPC: ${env.VPC_ID}"
                    echo "Cluster: ${env.ECS_CLUSTER}"
                    echo "Database endpoint: ${env.DB_HOST}"
                    echo "Using common DEV DB password secret"
                }
            }
        }

        stage('Production Approval') {
            when {
                expression { params.DEPLOY_ENV == 'prod' }
            }
            steps {
                input message: 'Approve deployment to PRODUCTION?',
                      ok: 'Deploy to PROD'
            }
        }

        stage('ECR Login') {
            steps {
                sh '''
                    aws ecr get-login-password --region $AWS_REGION |
                    docker login \
                      --username AWS \
                      --password-stdin \
                      $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com
                '''
            }
        }

        stage('Build Docker Images') {
            when {
                expression { params.DEPLOY_ENV == 'dev' }
            }
            steps {
                script {
                    env.IMAGE_TAG = env.BUILD_NUMBER
                    env.BACKEND_IMAGE =
                        "${env.AWS_ACCOUNT_ID}.dkr.ecr.${env.AWS_REGION}.amazonaws.com/${env.BACKEND_REPO}:${env.IMAGE_TAG}"
                    env.FRONTEND_IMAGE =
                        "${env.AWS_ACCOUNT_ID}.dkr.ecr.${env.AWS_REGION}.amazonaws.com/${env.FRONTEND_REPO}:${env.IMAGE_TAG}"
                }

                sh '''
                    docker build -t $BACKEND_REPO:$IMAGE_TAG ./app/backend
                    docker build -t $FRONTEND_REPO:$IMAGE_TAG ./app/frontend
                '''
            }
        }

        stage('Promote Existing Images') {
            when {
                expression { params.DEPLOY_ENV != 'dev' }
            }
            steps {
                script {
                    env.SOURCE_ENV =
                        params.DEPLOY_ENV == 'uat' ? 'dev' : 'uat'

                    env.IMAGE_TAG = sh(
                        script: """
                            aws ssm get-parameter \
                              --name /ecommerce/${env.SOURCE_ENV}/image-tag \
                              --query 'Parameter.Value' \
                              --output text
                        """,
                        returnStdout: true
                    ).trim()

                    if (!env.IMAGE_TAG || env.IMAGE_TAG == 'None') {
                        error("No promoted image tag found for ${env.SOURCE_ENV}")
                    }

                    env.SOURCE_BACKEND_IMAGE =
                        "${env.AWS_ACCOUNT_ID}.dkr.ecr.${env.AWS_REGION}.amazonaws.com/ecommerce-${env.SOURCE_ENV}-backend:${env.IMAGE_TAG}"

                    env.SOURCE_FRONTEND_IMAGE =
                        "${env.AWS_ACCOUNT_ID}.dkr.ecr.${env.AWS_REGION}.amazonaws.com/ecommerce-${env.SOURCE_ENV}-frontend:${env.IMAGE_TAG}"

                    env.BACKEND_IMAGE =
                        "${env.AWS_ACCOUNT_ID}.dkr.ecr.${env.AWS_REGION}.amazonaws.com/${env.BACKEND_REPO}:${env.IMAGE_TAG}"

                    env.FRONTEND_IMAGE =
                        "${env.AWS_ACCOUNT_ID}.dkr.ecr.${env.AWS_REGION}.amazonaws.com/${env.FRONTEND_REPO}:${env.IMAGE_TAG}"

                    echo "Promoting image tag ${env.IMAGE_TAG} from ${env.SOURCE_ENV} to ${env.DEPLOY_ENV}"
                }

                sh '''
                    docker pull $SOURCE_BACKEND_IMAGE
                    docker pull $SOURCE_FRONTEND_IMAGE

                    docker tag $SOURCE_BACKEND_IMAGE $BACKEND_IMAGE
                    docker tag $SOURCE_FRONTEND_IMAGE $FRONTEND_IMAGE
                '''
            }
        }

        stage('Push Images to ECR') {
            steps {
                sh '''
                    docker push $BACKEND_IMAGE
                    docker push $FRONTEND_IMAGE
                '''
            }
        }

        stage('Create CloudWatch Log Groups') {
            steps {
                sh '''
                    aws logs create-log-group \
                      --log-group-name "$BACKEND_LOG_GROUP" \
                      2>/dev/null || true

                    aws logs create-log-group \
                      --log-group-name "$FRONTEND_LOG_GROUP" \
                      2>/dev/null || true
                '''
            }
        }

        stage('Register Backend Task Definition') {
            steps {
                sh '''
                    cat > backend-task.json <<EOF
{
    "family": "$BACKEND_TASK_FAMILY",
    "networkMode": "awsvpc",
    "requiresCompatibilities": ["FARGATE"],
    "cpu": "256",
    "memory": "512",
    "executionRoleArn": "$EXECUTION_ROLE_ARN",
    "taskRoleArn": "$TASK_ROLE_ARN",
    "containerDefinitions": [
        {
            "name": "backend",
            "image": "$BACKEND_IMAGE",
            "essential": true,
            "portMappings": [
                {
                    "containerPort": 5000,
                    "protocol": "tcp"
                }
            ],
            "environment": [
                {"name": "PORT", "value": "5000"},
                {"name": "DB_HOST", "value": "$DB_HOST"},
                {"name": "DB_PORT", "value": "$DB_PORT"},
                {"name": "DB_NAME", "value": "$DB_NAME"},
                {"name": "DB_USER", "value": "$DB_USER"}
            ],
            "secrets": [
                {
                    "name": "DB_PASSWORD",
                    "valueFrom": "${DB_SECRET_ARN}:DB_PASSWORD::"
                }
            ],
            "logConfiguration": {
                "logDriver": "awslogs",
                "options": {
                    "awslogs-group": "$BACKEND_LOG_GROUP",
                    "awslogs-region": "$AWS_REGION",
                    "awslogs-stream-prefix": "backend"
                }
            }
        }
    ]
}
EOF

                    aws ecs register-task-definition \
                      --cli-input-json file://backend-task.json
                '''
            }
        }

        stage('Register Frontend Task Definition') {
            steps {
                sh '''
                    cat > frontend-task.json <<EOF
{
    "family": "$FRONTEND_TASK_FAMILY",
    "networkMode": "awsvpc",
    "requiresCompatibilities": ["FARGATE"],
    "cpu": "256",
    "memory": "512",
    "executionRoleArn": "$EXECUTION_ROLE_ARN",
    "taskRoleArn": "$TASK_ROLE_ARN",
    "containerDefinitions": [
        {
            "name": "frontend",
            "image": "$FRONTEND_IMAGE",
            "essential": true,
            "portMappings": [
                {
                    "containerPort": 80,
                    "protocol": "tcp"
                }
            ],
            "logConfiguration": {
                "logDriver": "awslogs",
                "options": {
                    "awslogs-group": "$FRONTEND_LOG_GROUP",
                    "awslogs-region": "$AWS_REGION",
                    "awslogs-stream-prefix": "frontend"
                }
            }
        }
    ]
}
EOF

                    aws ecs register-task-definition \
                      --cli-input-json file://frontend-task.json
                '''
            }
        }

        stage('Initialize Database') {
            steps {
                sh '''
                    BACKEND_SG=$(aws ec2 describe-security-groups \
                      --filters \
                        Name=vpc-id,Values=$VPC_ID \
                        Name=group-name,Values=$BACKEND_SG_NAME \
                      --query 'SecurityGroups[0].GroupId' \
                      --output text)

                    if [ "$BACKEND_SG" = "None" ] || [ -z "$BACKEND_SG" ]; then
                        echo "Backend security group not found"
                        exit 1
                    fi

                    cat > init-overrides.json <<'EOF'
{
    "containerOverrides": [
        {
            "name": "backend",
            "command": ["node", "init-db.js"]
        }
    ]
}
EOF

                    TASK_ARN=$(aws ecs run-task \
                      --cluster "$ECS_CLUSTER" \
                      --launch-type FARGATE \
                      --task-definition "$BACKEND_TASK_FAMILY" \
                      --network-configuration "awsvpcConfiguration={subnets=[$APP_SUBNETS],securityGroups=[$BACKEND_SG],assignPublicIp=DISABLED}" \
                      --overrides file://init-overrides.json \
                      --query 'tasks[0].taskArn' \
                      --output text)

                    if [ "$TASK_ARN" = "None" ] || [ -z "$TASK_ARN" ]; then
                        echo "Database initialization task could not start"
                        exit 1
                    fi

                    aws ecs wait tasks-stopped \
                      --cluster "$ECS_CLUSTER" \
                      --tasks "$TASK_ARN"

                    EXIT_CODE=$(aws ecs describe-tasks \
                      --cluster "$ECS_CLUSTER" \
                      --tasks "$TASK_ARN" \
                      --query "tasks[0].containers[?name=='backend'].exitCode | [0]" \
                      --output text)

                    echo "Database initialization exit code: $EXIT_CODE"

                    if [ "$EXIT_CODE" != "0" ]; then
                        echo "Database initialization failed"
                        aws ecs describe-tasks \
                          --cluster "$ECS_CLUSTER" \
                          --tasks "$TASK_ARN" \
                          --query 'tasks[0].containers[*].[name,reason,exitCode]' \
                          --output table
                        exit 1
                    fi
                '''
            }
        }

        stage('Deploy Backend Service') {
            steps {
                sh '''
                    BACKEND_SG=$(aws ec2 describe-security-groups \
                      --filters \
                        Name=vpc-id,Values=$VPC_ID \
                        Name=group-name,Values=$BACKEND_SG_NAME \
                      --query 'SecurityGroups[0].GroupId' \
                      --output text)

                    BACKEND_TG=$(aws elbv2 describe-target-groups \
                      --names "$BACKEND_TG_NAME" \
                      --query 'TargetGroups[0].TargetGroupArn' \
                      --output text)

                    TASK_DEF=$(aws ecs describe-task-definition \
                      --task-definition "$BACKEND_TASK_FAMILY" \
                      --query 'taskDefinition.taskDefinitionArn' \
                      --output text)

                    STATUS=$(aws ecs describe-services \
                      --cluster "$ECS_CLUSTER" \
                      --services "$BACKEND_SERVICE" \
                      --query 'services[0].status' \
                      --output text)

                    if [ "$STATUS" = "ACTIVE" ]; then
                        aws ecs update-service \
                          --cluster "$ECS_CLUSTER" \
                          --service "$BACKEND_SERVICE" \
                          --task-definition "$TASK_DEF" \
                          --desired-count 1
                    else
                        aws ecs create-service \
                          --cluster "$ECS_CLUSTER" \
                          --service-name "$BACKEND_SERVICE" \
                          --task-definition "$TASK_DEF" \
                          --desired-count 1 \
                          --launch-type FARGATE \
                          --health-check-grace-period-seconds 60 \
                          --network-configuration "awsvpcConfiguration={subnets=[$APP_SUBNETS],securityGroups=[$BACKEND_SG],assignPublicIp=DISABLED}" \
                          --load-balancers "targetGroupArn=$BACKEND_TG,containerName=backend,containerPort=5000"
                    fi

                    aws ecs wait services-stable \
                      --cluster "$ECS_CLUSTER" \
                      --services "$BACKEND_SERVICE"
                '''
            }
        }

        stage('Deploy Frontend Service') {
            steps {
                sh '''
                    FRONTEND_SG=$(aws ec2 describe-security-groups \
                      --filters \
                        Name=vpc-id,Values=$VPC_ID \
                        Name=group-name,Values=$FRONTEND_SG_NAME \
                      --query 'SecurityGroups[0].GroupId' \
                      --output text)

                    FRONTEND_TG=$(aws elbv2 describe-target-groups \
                      --names "$FRONTEND_TG_NAME" \
                      --query 'TargetGroups[0].TargetGroupArn' \
                      --output text)

                    TASK_DEF=$(aws ecs describe-task-definition \
                      --task-definition "$FRONTEND_TASK_FAMILY" \
                      --query 'taskDefinition.taskDefinitionArn' \
                      --output text)

                    STATUS=$(aws ecs describe-services \
                      --cluster "$ECS_CLUSTER" \
                      --services "$FRONTEND_SERVICE" \
                      --query 'services[0].status' \
                      --output text)

                    if [ "$STATUS" = "ACTIVE" ]; then
                        aws ecs update-service \
                          --cluster "$ECS_CLUSTER" \
                          --service "$FRONTEND_SERVICE" \
                          --task-definition "$TASK_DEF" \
                          --desired-count 1
                    else
                        aws ecs create-service \
                          --cluster "$ECS_CLUSTER" \
                          --service-name "$FRONTEND_SERVICE" \
                          --task-definition "$TASK_DEF" \
                          --desired-count 1 \
                          --launch-type FARGATE \
                          --health-check-grace-period-seconds 60 \
                          --network-configuration "awsvpcConfiguration={subnets=[$APP_SUBNETS],securityGroups=[$FRONTEND_SG],assignPublicIp=DISABLED}" \
                          --load-balancers "targetGroupArn=$FRONTEND_TG,containerName=frontend,containerPort=80"
                    fi

                    aws ecs wait services-stable \
                      --cluster "$ECS_CLUSTER" \
                      --services "$FRONTEND_SERVICE"
                '''
            }
        }

        stage('Verify Deployment') {
            steps {
                sh '''
                    echo "===== Backend Service ====="

                    aws ecs describe-services \
                      --cluster "$ECS_CLUSTER" \
                      --services "$BACKEND_SERVICE" \
                      --query 'services[0].[status,runningCount,desiredCount]' \
                      --output table

                    BACKEND_COUNTS=$(aws ecs describe-services \
                      --cluster "$ECS_CLUSTER" \
                      --services "$BACKEND_SERVICE" \
                      --query 'services[0].[runningCount,desiredCount]' \
                      --output text)

                    echo "===== Frontend Service ====="

                    aws ecs describe-services \
                      --cluster "$ECS_CLUSTER" \
                      --services "$FRONTEND_SERVICE" \
                      --query 'services[0].[status,runningCount,desiredCount]' \
                      --output table

                    FRONTEND_COUNTS=$(aws ecs describe-services \
                      --cluster "$ECS_CLUSTER" \
                      --services "$FRONTEND_SERVICE" \
                      --query 'services[0].[runningCount,desiredCount]' \
                      --output text)

                    if [ "$BACKEND_COUNTS" != "1	1" ]; then
                        echo "Backend service is not healthy"
                        exit 1
                    fi

                    if [ "$FRONTEND_COUNTS" != "1	1" ]; then
                        echo "Frontend service is not healthy"
                        exit 1
                    fi

                    echo "Deployment verification successful"
                '''
            }
        }

        stage('Save Promotion Record') {
            steps {
                sh '''
                    aws ssm put-parameter \
                      --name "/ecommerce/$DEPLOY_ENV/image-tag" \
                      --type String \
                      --value "$IMAGE_TAG" \
                      --overwrite

                    echo "Saved image tag $IMAGE_TAG for $DEPLOY_ENV"
                '''
            }
        }
    }

    post {
        success {
            echo "======================================"
            echo " ${params.DEPLOY_ENV.toUpperCase()} DEPLOYMENT SUCCESSFUL"
            echo "======================================"
        }

        failure {
            echo "Deployment failed. Check the failed stage and Jenkins console output."
        }
    }
}

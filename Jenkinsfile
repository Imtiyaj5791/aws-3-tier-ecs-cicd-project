
pipeline {
    agent any

    environment {
        AWS_REGION = 'ap-south-1'
        AWS_DEFAULT_REGION = 'ap-south-1'
        AWS_ACCOUNT_ID = '857909159927'

        ECS_CLUSTER = 'ecommerce-dev-cluster'

        BACKEND_REPO = 'ecommerce-dev-backend'
        FRONTEND_REPO = 'ecommerce-dev-frontend'

        BACKEND_SERVICE = 'ecommerce-dev-backend-service'
        FRONTEND_SERVICE = 'ecommerce-dev-frontend-service'

        BACKEND_TASK_FAMILY = 'ecommerce-dev-backend'
        FRONTEND_TASK_FAMILY = 'ecommerce-dev-frontend'

        IMAGE_TAG = "${BUILD_NUMBER}"

        BACKEND_IMAGE = "857909159927.dkr.ecr.ap-south-1.amazonaws.com/ecommerce-dev-backend:${BUILD_NUMBER}"
        FRONTEND_IMAGE = "857909159927.dkr.ecr.ap-south-1.amazonaws.com/ecommerce-dev-frontend:${BUILD_NUMBER}"

        DB_HOST = 'ecommerce-dev-postgres.cd028im2ynd1.ap-south-1.rds.amazonaws.com'
        DB_NAME = 'ecommerce'
        DB_USER = 'dbadmin'

        DB_SECRET_ARN = 'arn:aws:secretsmanager:ap-south-1:857909159927:secret:ecommerce/dev/db-password-pXjgV6'

        EXECUTION_ROLE_ARN = 'arn:aws:iam::857909159927:role/ecommerce-dev-ecs-execution-role'
        TASK_ROLE_ARN = 'arn:aws:iam::857909159927:role/ecommerce-dev-ecs-task-role'
    }

    stages {

        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('ECR Login') {
            steps {
                sh '''
                    aws ecr get-login-password --region $AWS_REGION |
                    docker login --username AWS --password-stdin \
                    $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com
                '''
            }
        }

        stage('Build Docker Images') {
            steps {
                sh '''
                    docker build -t $BACKEND_REPO:$IMAGE_TAG ./app/backend
                    docker build -t $FRONTEND_REPO:$IMAGE_TAG ./app/frontend
                '''
            }
        }

        stage('Push Images to ECR') {
            steps {
                sh '''
                    docker tag $BACKEND_REPO:$IMAGE_TAG $BACKEND_IMAGE
                    docker tag $FRONTEND_REPO:$IMAGE_TAG $FRONTEND_IMAGE

                    docker push $BACKEND_IMAGE
                    docker push $FRONTEND_IMAGE
                '''
            }
        }

        stage('Create CloudWatch Log Groups') {
            steps {
                sh '''
                    aws logs create-log-group \
                    --log-group-name /ecs/ecommerce-dev-backend \
                    2>/dev/null || true

                    aws logs create-log-group \
                    --log-group-name /ecs/ecommerce-dev-frontend \
                    2>/dev/null || true
                '''
            }
        }

        stage('Register Backend Task Definition') {
            steps {
                sh '''
                    cat > backend-task.json <<EOF
{
    "family": "ecommerce-dev-backend",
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
                {"name": "DB_PORT", "value": "5432"},
                {"name": "DB_NAME", "value": "$DB_NAME"},
                {"name": "DB_USER", "value": "$DB_USER"}
            ],
            "secrets": [
                {
                    "name": "DB_PASSWORD",
                    "valueFrom": "$DB_SECRET_ARN"
                }
            ],
            "logConfiguration": {
                "logDriver": "awslogs",
                "options": {
                    "awslogs-group": "/ecs/ecommerce-dev-backend",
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
    "family": "ecommerce-dev-frontend",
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
                    "awslogs-group": "/ecs/ecommerce-dev-frontend",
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
                    Name=vpc-id,Values=vpc-0a2e7c1e2f8196027 \
                    Name=group-name,Values=ecommerce-dev-backend-sg \
                    --query 'SecurityGroups[0].GroupId' \
                    --output text)

                    cat > init-overrides.json <<'EOF'
{
    "containerOverrides": [
        {
            "name": "backend",
            "command": [
                "node",
                "-e",
                "const {Pool}=require('pg'); const p=new Pool({host:process.env.DB_HOST,port:5432,database:process.env.DB_NAME,user:process.env.DB_USER,password:process.env.DB_PASSWORD,ssl:{rejectUnauthorized:false}}); (async()=>{console.log('Connecting to database...'); await p.query('CREATE TABLE IF NOT EXISTS products (id SERIAL PRIMARY KEY, name VARCHAR(100) NOT NULL, price NUMERIC(10,2) NOT NULL)'); console.log('Products table checked'); const r=await p.query('SELECT COUNT(*) FROM products'); if(Number(r.rows[0].count)===0){await p.query('INSERT INTO products (name,price) VALUES ($1,$2),($3,$4),($5,$6)', ['Laptop',75000,'Headphones',2500,'Keyboard',1500]);} console.log('Database initialization completed'); await p.end()})().catch(async e=>{console.error('DATABASE INITIALIZATION ERROR:',e); try{await p.end()}catch{} process.exit(1)})"
            ]
        }
    ]
}
EOF

                    TASK_ARN=$(aws ecs run-task \
                    --cluster $ECS_CLUSTER \
                    --launch-type FARGATE \
                    --task-definition $BACKEND_TASK_FAMILY \
                    --network-configuration "awsvpcConfiguration={subnets=[subnet-015b52241ae904f4b,subnet-057cc409896908e6c],securityGroups=[$BACKEND_SG],assignPublicIp=DISABLED}" \
                    --overrides file://init-overrides.json \
                    --query 'tasks[0].taskArn' \
                    --output text)

                    if [ "$TASK_ARN" = "None" ] || [ -z "$TASK_ARN" ]; then
                        echo "Database initialization task could not start"
                        exit 1
                    fi

                    aws ecs wait tasks-stopped \
                    --cluster $ECS_CLUSTER \
                    --tasks $TASK_ARN

                    EXIT_CODE=$(aws ecs describe-tasks \
                    --cluster $ECS_CLUSTER \
                    --tasks $TASK_ARN \
                    --query 'tasks[0].containers[0].exitCode' \
                    --output text)

                    echo "Database initialization exit code: $EXIT_CODE"

                    if [ "$EXIT_CODE" != "0" ]; then
                        echo "Database initialization failed"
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
                    Name=vpc-id,Values=vpc-0a2e7c1e2f8196027 \
                    Name=group-name,Values=ecommerce-dev-backend-sg \
                    --query 'SecurityGroups[0].GroupId' \
                    --output text)

                    BACKEND_TG=$(aws elbv2 describe-target-groups \
                    --names ecommerce-dev-backend-tg \
                    --query 'TargetGroups[0].TargetGroupArn' \
                    --output text)

                    TASK_DEF=$(aws ecs describe-task-definition \
                    --task-definition $BACKEND_TASK_FAMILY \
                    --query 'taskDefinition.taskDefinitionArn' \
                    --output text)

                    STATUS=$(aws ecs describe-services \
                    --cluster $ECS_CLUSTER \
                    --services $BACKEND_SERVICE \
                    --query 'services[0].status' \
                    --output text)

                    if [ "$STATUS" = "ACTIVE" ]; then

                        aws ecs update-service \
                        --cluster $ECS_CLUSTER \
                        --service $BACKEND_SERVICE \
                        --task-definition $TASK_DEF \
                        --desired-count 1

                    else

                        aws ecs create-service \
                        --cluster $ECS_CLUSTER \
                        --service-name $BACKEND_SERVICE \
                        --task-definition $TASK_DEF \
                        --desired-count 1 \
                        --launch-type FARGATE \
                        --health-check-grace-period-seconds 60 \
                        --network-configuration "awsvpcConfiguration={subnets=[subnet-015b52241ae904f4b,subnet-057cc409896908e6c],securityGroups=[$BACKEND_SG],assignPublicIp=DISABLED}" \
                        --load-balancers "targetGroupArn=$BACKEND_TG,containerName=backend,containerPort=5000"

                    fi

                    aws ecs wait services-stable \
                    --cluster $ECS_CLUSTER \
                    --services $BACKEND_SERVICE
                '''
            }
        }

        stage('Deploy Frontend Service') {
            steps {
                sh '''
                    FRONTEND_SG=$(aws ec2 describe-security-groups \
                    --filters \
                    Name=vpc-id,Values=vpc-0a2e7c1e2f8196027 \
                    Name=group-name,Values=ecommerce-dev-frontend-sg \
                    --query 'SecurityGroups[0].GroupId' \
                    --output text)

                    FRONTEND_TG=$(aws elbv2 describe-target-groups \
                    --names ecommerce-dev-frontend-tg \
                    --query 'TargetGroups[0].TargetGroupArn' \
                    --output text)

                    TASK_DEF=$(aws ecs describe-task-definition \
                    --task-definition $FRONTEND_TASK_FAMILY \
                    --query 'taskDefinition.taskDefinitionArn' \
                    --output text)

                    STATUS=$(aws ecs describe-services \
                    --cluster $ECS_CLUSTER \
                    --services $FRONTEND_SERVICE \
                    --query 'services[0].status' \
                    --output text)

                    if [ "$STATUS" = "ACTIVE" ]; then

                        aws ecs update-service \
                        --cluster $ECS_CLUSTER \
                        --service $FRONTEND_SERVICE \
                        --task-definition $TASK_DEF \
                        --desired-count 1

                    else

                        aws ecs create-service \
                        --cluster $ECS_CLUSTER \
                        --service-name $FRONTEND_SERVICE \
                        --task-definition $TASK_DEF \
                        --desired-count 1 \
                        --launch-type FARGATE \
                        --health-check-grace-period-seconds 60 \
                        --network-configuration "awsvpcConfiguration={subnets=[subnet-015b52241ae904f4b,subnet-057cc409896908e6c],securityGroups=[$FRONTEND_SG],assignPublicIp=DISABLED}" \
                        --load-balancers "targetGroupArn=$FRONTEND_TG,containerName=frontend,containerPort=80"

                    fi

                    aws ecs wait services-stable \
                    --cluster $ECS_CLUSTER \
                    --services $FRONTEND_SERVICE
                '''
            }
        }

        stage('Verify Deployment') {
            steps {
                sh '''
                    echo "===== Backend Service ====="

                    aws ecs describe-services \
                    --cluster $ECS_CLUSTER \
                    --services $BACKEND_SERVICE \
                    --query 'services[0].[status,runningCount,desiredCount]' \
                    --output table

                    echo "===== Frontend Service ====="

                    aws ecs describe-services \
                    --cluster $ECS_CLUSTER \
                    --services $FRONTEND_SERVICE \
                    --query 'services[0].[status,runningCount,desiredCount]' \
                    --output table

                    echo "===== DEV Deployment Completed ====="
                '''
            }
        }
    }
}

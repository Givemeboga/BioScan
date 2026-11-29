// =============================================================================
// Jenkinsfile BioScan : pipeline CI/CD déclaratif (multibranche)
// Propriétaire : M1. Les autres membres NE modifient PAS ce fichier :
//   M2 -> scripts/test.sh        (tests unitaires et d'intégration)
//   M3 -> scripts/smoke.sh       (smoke tests) + Dockerfiles + k8s/
//   M4 -> scripts/security-scan.sh (OWASP, pip-audit, npm audit, Trivy)
//
// A REMPLIR avant le premier build : DOCKERHUB_USER et NEXUS_URL ci-dessous.
//
// Credentials Jenkins attendus (Manage Jenkins > Credentials) :
//   nexus-creds         Username/Password   utilisateur Nexus de CI (jenkins-ci)
//   registry-creds      Username/Password   compte Docker Hub (jeton d'accès)
//   kubeconfig-minikube Secret file         kubeconfig aplati de Minikube
//   nvd-api-key         Secret text         clé API NVD (peut être vide)
// Outils/serveurs Jenkins attendus :
//   serveur SonarQube nommé 'sonarqube' (Manage Jenkins > System)
//   installation 'sonar-scanner' (Manage Jenkins > Tools)
//
// Règle de livraison : un échec à une étape bloque toutes les suivantes.
// Déploiement et smoke tests : uniquement depuis 'main' ou un tag.
// =============================================================================
pipeline {
  agent any

  options {
    timestamps()
    timeout(time: 60, unit: 'MINUTES')
    buildDiscarder(logRotator(numToKeepStr: '20'))
    disableConcurrentBuilds()
  }

  environment {
    DOCKERHUB_USER = '<compte-dockerhub>'
    REGISTRY       = "docker.io/${DOCKERHUB_USER}"
    NEXUS_URL      = 'http://<ip-machine-B>:8081'
    K8S_NAMESPACE  = 'bioscan'
    BASE_VERSION   = '1.0'
  }

  stages {

    stage('Initialisation') {
      steps {
        script {
          def branch = env.BRANCH_NAME ?: 'local'
          env.IS_RELEASE   = (branch == 'main' || env.TAG_NAME) ? 'true' : 'false'
          env.APP_VERSION  = (env.IS_RELEASE == 'true') ? "${BASE_VERSION}.${env.BUILD_NUMBER}" : "${BASE_VERSION}.${env.BUILD_NUMBER}-SNAPSHOT"
          env.NEXUS_REPO   = (env.IS_RELEASE == 'true') ? 'bioscan-releases' : 'bioscan-snapshots'
          env.BACKEND_IMG  = "${REGISTRY}/bioscan-backend:${env.APP_VERSION}"
          env.FRONTEND_IMG = "${REGISTRY}/bioscan-frontend:${env.APP_VERSION}"
          currentBuild.displayName = "#${env.BUILD_NUMBER} ${env.APP_VERSION}"
          echo "Branche=${branch} Version=${env.APP_VERSION} Release=${env.IS_RELEASE} Nexus=${env.NEXUS_REPO}"
        }
        sh 'chmod +x scripts/*.sh && mkdir -p reports'
      }
    }

    stage('Checkout') {
      steps { checkout scm }
    }

    stage('Build') {
      steps {
        sh '''
          set -e
          cd backend
          python3 -m venv .venv
          . .venv/bin/activate
          pip install --quiet --upgrade pip
          pip install --quiet -r requirements.txt
          pip install --quiet -r requirements-dev.txt
          pip freeze > ../reports/backend-dependencies.txt
        '''
        sh 'cd frontend && npm ci && npm run build'
      }
    }

    stage('Tests unitaires et intégration') {
      steps { sh './scripts/test.sh' }
      post {
        always { junit allowEmptyResults: true, testResults: 'reports/junit-*.xml' }
      }
    }

    stage('SonarQube') {
      steps {
        script {
          def scannerHome = tool 'sonar-scanner'
          withSonarQubeEnv('sonarqube') {
            sh "${scannerHome}/bin/sonar-scanner -Dsonar.projectVersion=${env.APP_VERSION}"
          }
        }
      }
    }

    stage('Quality Gate') {
      steps {
        timeout(time: 5, unit: 'MINUTES') {
          waitForQualityGate abortPipeline: true
        }
      }
    }

    stage('Scan des dépendances') {
      steps {
        withCredentials([string(credentialsId: 'nvd-api-key', variable: 'NVD_API_KEY')]) {
          sh './scripts/security-scan.sh deps'
        }
      }
    }

    stage('Package et publication Nexus') {
      steps {
        sh '''
          set -e
          (cd backend && zip -qr ../bioscan-backend-${APP_VERSION}.zip . -x ".venv/*" "tests/*" "__pycache__/*" "*/__pycache__/*")
          (cd frontend/build && zip -qr ../../bioscan-frontend-${APP_VERSION}.zip .)
        '''
        withCredentials([usernamePassword(credentialsId: 'nexus-creds', usernameVariable: 'NX_USER', passwordVariable: 'NX_PASS')]) {
          sh '''
            set -e
            for PART in backend frontend; do
              FILE=bioscan-${PART}-${APP_VERSION}.zip
              curl --fail -sS -u "$NX_USER:$NX_PASS" --upload-file "$FILE" \
                "$NEXUS_URL/repository/$NEXUS_REPO/$PART/${APP_VERSION}/$FILE"
              echo "Publié : $NEXUS_URL/repository/$NEXUS_REPO/$PART/${APP_VERSION}/$FILE"
            done
          '''
        }
      }
    }

    stage('Build des images Docker') {
      steps {
        sh '''
          set -e
          docker build -t "$BACKEND_IMG" backend
          docker build -t "$FRONTEND_IMG" frontend
        '''
      }
    }

    stage('Scan Trivy') {
      steps { sh './scripts/security-scan.sh images' }
    }

    stage('Push au registre') {
      steps {
        withCredentials([usernamePassword(credentialsId: 'registry-creds', usernameVariable: 'RG_USER', passwordVariable: 'RG_PASS')]) {
          sh '''
            set -e
            echo "$RG_PASS" | docker login -u "$RG_USER" --password-stdin
            docker push "$BACKEND_IMG"
            docker push "$FRONTEND_IMG"
          '''
        }
      }
    }

    stage('Déploiement Minikube') {
      when { expression { env.IS_RELEASE == 'true' } }
      steps {
        withCredentials([file(credentialsId: 'kubeconfig-minikube', variable: 'KUBECONFIG')]) {
          // Les conteneurs des Deployments doivent s'appeler 'backend' et 'frontend'.
          sh '''
            set -e
            kubectl apply -f k8s/
            kubectl -n "$K8S_NAMESPACE" set image deployment/bioscan-backend backend="$BACKEND_IMG"
            kubectl -n "$K8S_NAMESPACE" set image deployment/bioscan-frontend frontend="$FRONTEND_IMG"
            if ! kubectl -n "$K8S_NAMESPACE" rollout status deployment/bioscan-backend --timeout=180s \
               || ! kubectl -n "$K8S_NAMESPACE" rollout status deployment/bioscan-frontend --timeout=180s; then
              echo "Echec du déploiement : retour à la révision précédente"
              kubectl -n "$K8S_NAMESPACE" rollout undo deployment/bioscan-backend || true
              kubectl -n "$K8S_NAMESPACE" rollout undo deployment/bioscan-frontend || true
              exit 1
            fi
            kubectl -n "$K8S_NAMESPACE" get pods,svc -o wide | tee reports/deploy-status.txt
          '''
        }
      }
    }

    stage('Smoke tests') {
      when { expression { env.IS_RELEASE == 'true' } }
      steps {
        withCredentials([file(credentialsId: 'kubeconfig-minikube', variable: 'KUBECONFIG')]) {
          sh './scripts/smoke.sh | tee reports/smoke-tests.txt'
        }
      }
    }
  }

  post {
    always {
      archiveArtifacts artifacts: 'reports/**', allowEmptyArchive: true
      sh 'docker logout || true'
    }
    success { echo "Pipeline réussi : version ${env.APP_VERSION}" }
    failure { echo "Pipeline en échec : voir l'étape rouge. Les étapes suivantes n'ont pas été exécutées." }
  }
}

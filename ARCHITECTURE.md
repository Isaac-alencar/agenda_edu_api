# Arquitetura

Este documento descreve algumas das decisões relevantes de arquitetura do projeto, fundamentais no sistema de gestão de comunicados escolares.

## Banco de Dados

### Arquitetura Multi-Tenant

O sistema foi projetado com uma arquitetura "**multi-tenant**" onde a **School** (escola) é a entidade principal de organização. Todos os recursos principais são vinculados a uma escola:

- **Users** (funcionários) pertencem a uma escola
- **Klasses** (turmas) pertencem a uma escola
- **Students** (estudantes) pertencem a uma escola
- **SchoolAnnouncements** (comunicados) pertencem a uma escola

Esta decisão garante isolamento de dados entre escolas e simplifica queries de segurança, já que todos os recursos podem ser filtrados por `school_id`.

### Relacionamentos Many-to-Many com Tabelas Pivô

#### Estudantes e Turmas

Optamos por tabelas de junção simples (sem ID primário) para relacionamentos many-to-many:

```ruby
create_table "students_classes", id: false do |t|
  t.bigint "student_id"
  t.bigint "class_id"
end

add_foreign_key "students_classes", "students", on_delete: :cascade
add_foreign_key "students_classes", "klasses", column: "class_id", on_delete: :cascade
```

**Decisões:**
- `id: false` - não há necessidade de chave primária própria para simples associações
- `on_delete: :cascade` - quando um estudante ou turma é removido, as associações são automaticamente limpas
- Índices em ambas as colunas para otimizar queries bidirecionais

#### Estudantes e Responsáveis

```ruby
create_table "students_parents", id: false do |t|
  t.bigint "student_id"
  t.bigint "parents_id"
end

add_foreign_key "students_parents", "students", on_delete: :cascade
add_foreign_key "students_parents", "parents", column: "parents_id", on_delete: :cascade
```

Mesma estratégia: tabela pivô simples com cascata para manter integridade referencial.

### Sistema de Comunicados: Targets e Deliveries

O sistema de comunicados utiliza duas tabelas intermediárias com propósitos distintos:

#### 1. Announcement Targets - Definição de Destinatários

```ruby
create_table "announcement_targets" do |t|
  t.bigint "school_announcement_id", null: false
  t.string "target_type", null: false  # Polimorfismo
  t.bigint "target_id", null: false
end

add_index "announcement_targets",
  ["school_announcement_id", "target_type", "target_id"],
  unique: true  # Previne targets duplicados
```

**Decisão de Design: Associação Polimórfica**

Utilizamos **polimorfismo** para permitir que um comunicado tenha como alvo diferentes tipos de entidades:

- **School** - comunicado para toda a escola
- **Klass** - comunicado para uma turma específica
- **Student** - comunicado para estudante(s) específico(s)

**Por que não uma tabela para cada tipo?**
- Evita redundância de estrutura e código
- Facilita queries genéricas sobre todos os targets
- Permite adicionar novos tipos de target sem migrations adicionais
- Padrão Rails idiomático com `belongs_to :target, polymorphic: true`

**Trade-off:** Não é possível criar foreign keys diretas para targets polimórficos, mas ganhamos flexibilidade. A validação é feita na camada de aplicação.

#### 2. Announcement Deliveries - Entregas Individualizadas

```ruby
create_table "announcement_deliveries" do |t|
  t.bigint "parent_id", null: false
  t.bigint "school_announcement_id", null: false
  t.datetime "read_at"  # Rastreamento de leitura
end

add_index "announcement_deliveries",
  ["school_announcement_id", "parent_id"],
  unique: true  # Garante uma entrega por responsável
```

**Decisão de Design: Tabela Separada para Entregas**

Em vez de simplesmente resolver os IDs dos responsáveis e enviá-los diretamente, criamos **registros persistentes de entrega**. Esta decisão oferece:

**Vantagens:**
1. **Rastreamento de status** - sabemos se cada responsável leu o comunicado (`read_at`)
2. **Estatísticas precisas** - podemos calcular quantos leram vs. não leram
3. **Auditoria** - histórico completo de quando foi entregue e quando foi lido
4. **Performance em queries** - agregações eficientes sem precisar recalcular targets
5. **Idempotência** - índice único previne duplicatas automáticamente

**Por que não armazenar apenas os IDs?**
- IDs simples não permitem rastrear estado (lido/não lido)
- Seria necessário recalcular targets toda vez para estatísticas
- Perdemos o timestamp de entrega e leitura
- Dificuldade em implementar funcionalidades como "marcar como lido"

**Trade-off:** Mais espaço em disco, mas queries muito mais eficientes e funcionalidades ricas de rastreamento.

#### Fluxo de Dados: Targets → Deliveries

```
1. Comunicado criado com targets (School/Klass/Student)
   └─> announcement_targets armazena QUEM DEVE receber

2. Comunicado aprovado → Job em background
   └─> Resolve targets para IDs de responsáveis
   └─> Cria registros em announcement_deliveries (uma por responsável)

3. Responsável acessa sistema
   └─> Query em announcement_deliveries retorna comunicados
   └─> Pode marcar como lido (atualiza read_at)

4. Estatísticas
   └─> Agregação direta em announcement_deliveries
   └─> Sem necessidade de recalcular targets
```

Este design de duas camadas separa **intenção** (quem deveria receber) de **execução** (quem efetivamente recebeu e quando leu).

### Normalização e Evitando Anomalias

**Prevenção de Duplicatas:**
```ruby
# Índice único garante que não podemos criar:
# - Mesmo target duas vezes para um comunicado
unique: [:school_announcement_id, :target_type, :target_id]

# - Mesma entrega duas vezes para um responsável
unique: [:school_announcement_id, :parent_id]
```

**Integridade Referencial:**
```ruby
add_foreign_key "announcement_deliveries", "parents"
add_foreign_key "announcement_deliveries", "school_announcements"
add_foreign_key "announcement_targets", "school_announcements"

# Dependências em models
has_many :announcement_targets, dependent: :destroy
has_many :announcement_deliveries, dependent: :destroy
```

Quando um comunicado é deletado, targets e deliveries são automaticamente removidos.

## Estrutura do Código

### Design RESTful: Recursos ao Invés de Actions Customizadas

A API segue rigorosamente os princípios **REST**, tratando toda operação como uma **manipulação de recurso**. Não existem "custom actions" - apenas operações em recursos aninhados.

#### Exemplo: Aprovação de Comunicado

** Abordagem não-RESTful (custom action):**
```ruby
# routes.rb
post 'announcements/:id/approve'  # Custom action

# announcements_controller.rb
def approve  # Método custom no controller principal
  @announcement.update!(status: :approved)
end
```

**Abordagem RESTful (recurso aninhado):**
```ruby
# routes.rb
resources :announcements do
  post :approve, to: "announcements/approvals#create"
end

# announcements/approvals_controller.rb
class ApprovalsController < Api::BaseController
  def create  # Operação REST padrão: criar uma "aprovação"
    @announcement.update!(status: :approved)
  end
end
```

**Por que este design?**

1. **Semântica clara** - `POST /announcements/:id/approve` cria um recurso "approval"
2. **Separation of Concerns** - cada controller tem uma responsabilidade única
3. **Testabilidade** - controllers menores e focados são mais fáceis de testar
4. **Escalabilidade** - fácil adicionar lógica específica (validações, logs) sem inflar controllers principais
5. **RESTful idiomático** - segue convenções da comunidade Rails

#### Outros Exemplos na API

**Marcar comunicado como lido:**
```ruby
POST /parents/:parent_id/announcement_deliveries/:id/mark_as_read
# Rota para: announcement_deliveries/reads#create

# Tradução: "Criar um recurso 'read' para esta delivery"
```

**Estatísticas de comunicado:**
```ruby
GET /schools/:school_id/announcements/:id/statistics
# Rota para: announcements/statistics#show

# Tradução: "Mostrar o recurso 'statistics' deste comunicado"
```

**Estrutura de controllers resultante:**
```
app/controllers/api/v1/
├── schools/
│   ├── announcements_controller.rb           # CRUD padrão
│   └── announcements/
│       ├── approvals_controller.rb           # Recurso: aprovação
│       └── statistics_controller.rb          # Recurso: estatísticas
└── parents/
    ├── announcement_deliveries_controller.rb # CRUD de entregas
    └── announcement_deliveries/
        └── reads_controller.rb               # Recurso: marcação de leitura
```

### Organização de Código: Concerns para Regras de Negócio

Seguimos o padrão Rails de **Concerns** para extrair e isolar comportamentos específicos dos models, evitando "fat models" e promovendo reusabilidade.

#### Estrutura de Concerns

```ruby
# app/models/school_announcement.rb
class SchoolAnnouncement < ApplicationRecord
  include Deliverable   # Comportamento de criação de entregas
  include Statistics    # Comportamento de cálculo de estatísticas

  # Model mantém apenas:
  # - Associações básicas
  # - Validações
  # - Scopes simples
  # - Callbacks
end
```

#### Concern: Deliverable

**Responsabilidade:** Toda lógica relacionada à criação e gerenciamento de entregas.

```ruby
# app/models/school_announcement/deliverable.rb
module SchoolAnnouncement::Deliverable
  extend ActiveSupport::Concern

  included do
    has_many :announcement_targets, dependent: :destroy
    has_many :announcement_deliveries, dependent: :destroy
    has_many :parents, through: :announcement_deliveries
  end

  def create_deliveries_async
    CreateAnnouncementDeliveriesJob.perform_later(id)
  end

  def create_deliveries!
    parent_ids = collect_target_parent_ids.uniq
    return if parent_ids.empty?
    bulk_insert_deliveries(parent_ids)
  end

  private
    def collect_target_parent_ids
      # Lógica de resolução de targets para IDs de responsáveis
    end

    def bulk_insert_deliveries(parent_ids)
      # Inserção em lote otimizada
    end
end
```

**Benefícios:**
- Model principal não precisa conhecer detalhes de resolução de targets
- Métodos privados ficam encapsulados no concern
- Pode ser testado isoladamente
- Se outro model precisar de lógica similar, pode incluir o concern

#### Concern: Statistics

**Responsabilidade:** Cálculo e agregação de estatísticas de entrega.

```ruby
# app/models/school_announcement/statistics.rb
module SchoolAnnouncement::Statistics
  extend ActiveSupport::Concern

  def delivery_statistics
    counts = delivery_counts
    {
      total_recipients: counts[:total],
      read_count: counts[:read],
      unread_count: counts[:unread],
      read_percentage: calculate_read_percentage(counts[:read], counts[:total])
    }
  end

  private
    def delivery_counts
      # Query SQL otimizada com agregações
      AnnouncementDelivery.where(school_announcement_id: id)
        .select(
          "COUNT(*) as total",
          "COUNT(CASE WHEN read_at IS NOT NULL THEN 1 END) as read_count",
          "COUNT(CASE WHEN read_at IS NULL THEN 1 END) as unread_count"
        ).take
    end
end
```

**Benefícios:**
- Separação clara: cálculos estatísticos em um módulo dedicado
- Queries SQL complexas não poluem o model principal
- Fácil adicionar novas métricas sem modificar `SchoolAnnouncement`
- Testável independentemente

#### Convenção de Namespacing

```
app/models/
├── school_announcement.rb              # Model principal
└── school_announcement/
    ├── deliverable.rb                  # Concern
    └── statistics.rb                   # Concern
```

Usamos **namespacing** (`SchoolAnnouncement::Deliverable`) ao invés de concerns genéricos (`Deliverable`) para:
- Evitar conflitos de nomes
- Deixar claro que são específicos para `SchoolAnnouncement`
- Facilitar navegação no código

### Background Jobs: Design Agnóstico e Escalável

#### Arquitetura de Jobs

Utilizamos **Active Job** como interface e **Solid Queue** como backend, mas o design é agnóstico ao adapter.

```ruby
# config/application.rb
config.active_job.queue_adapter = :solid_queue  # Facilmente substituível

# config/queue.yml - Configuração específica do Solid Queue
production:
  dispatchers:
    - polling_interval: 1
      batch_size: 500
  workers:
    - queues: "*"
      threads: 3
      processes: <%= ENV.fetch("JOB_CONCURRENCY", 1) %>
```

#### Job de Criação de Entregas

```ruby
# app/jobs/create_announcement_deliveries_job.rb
class CreateAnnouncementDeliveriesJob < ApplicationJob
  queue_as :default
  retry_on ActiveRecord::RecordNotFound, wait: 5.seconds, attempts: 3

  def perform(announcement_id)
    announcement = SchoolAnnouncement.find(announcement_id)
    announcement.create_deliveries!
  end
end
```

**Decisões de Design:**

1. **Job recebe apenas ID, não objetos**
   - Objetos podem ficar stale entre enqueue e execução
   - Serialização de ActiveRecord é problemática
   - Job sempre busca estado atual do banco

2. **Lógica de negócio no model, não no job**
   ```ruby
   # Ruim: Job contém lógica de negócio
   def perform(announcement_id)
     announcement = SchoolAnnouncement.find(announcement_id)
     parent_ids = announcement.targets.flat_map { |t| t.resolve_parents }
     parent_ids.each { |id| DeliveryRecord.create!(...) }
   end

   # Bom: Job delega para model
   def perform(announcement_id)
     announcement = SchoolAnnouncement.find(announcement_id)
     announcement.create_deliveries!  # Model conhece regras de negócio
   end
   ```

3. **Retry strategy**
   - `RecordNotFound` com retry: comunicado pode estar em transação ainda não commitada
   - 3 tentativas com 5 segundos de intervalo
   - Outros erros sobem para monitoramento

#### Otimização: Bulk Inserts

```ruby
def bulk_insert_deliveries(parent_ids)
  delivery_records = parent_ids.map do |parent_id|
    {
      parent_id: parent_id,
      school_announcement_id: id,
      created_at: Time.current,
      updated_at: Time.current
    }
  end

  delivery_records.each_slice(1000) do |batch|
    AnnouncementDelivery.insert_all(
      batch,
      unique_by: [:school_announcement_id, :parent_id]
    )
  end
end
```

**Por que bulk insert?**
- **Performance:** 1 query SQL para 1000 registros vs. 1000 queries individuais
- **Transação única:** atomicidade para cada lote
- **`unique_by`:** ignora duplicatas silenciosamente usando índice único do banco
- **Batching (1000):** previne queries muito grandes que podem causar timeout

#### Callback para Agendamento Automático

```ruby
# app/models/school_announcement.rb
after_commit :schedule_delivery_creation, on: :update, if: :should_create_deliveries?

private
  def should_create_deliveries?
    saved_change_to_status? && approved? && announcement_targets.exists?
  end

  def schedule_delivery_creation
    create_deliveries_async
  end
```

**Decisões:**
- `after_commit` (não `after_save`) - garante que transação foi confirmada
- Guard clauses - só agenda se status mudou para approved E existem targets
- Job enfileirado automaticamente, sem necessidade de chamada manual

#### Agnosticismo de Meio de Envio

O sistema foi projetado para ser **agnóstico ao meio de entrega**. Atualmente criamos registros de "delivery", mas a arquitetura permite extensão para:

**SMS:**
```ruby
module SchoolAnnouncement::SmsNotifier
  def notify_via_sms
    announcement_deliveries.unread.find_each do |delivery|
      SmsJob.perform_later(delivery.parent.phone, notification_text)
    end
  end
end
```

**Email:**
```ruby
module SchoolAnnouncement::EmailNotifier
  def notify_via_email
    announcement_deliveries.unread.find_each do |delivery|
      AnnouncementMailer.notify(delivery).deliver_later
    end
  end
end
```

**Push Notifications:**
```ruby
module SchoolAnnouncement::PushNotifier
  def notify_via_push
    announcement_deliveries.unread.find_each do |delivery|
      PushJob.perform_later(delivery.parent.device_tokens, notification_payload)
    end
  end
end
```

A separação entre **delivery records** (quem recebeu) e **meio de notificação** (como foram notificados) permite:
- Múltiplos canais de notificação para mesma delivery
- Rastreamento independente por canal
- Adicionar novos meios sem alterar modelo de dados core

### API: Base Controller com Concerns Transversais

```ruby
# app/controllers/api/base_controller.rb
class Api::BaseController < ActionController::Base
  skip_forgery_protection              # APIs não usam CSRF tokens
  before_action :set_default_format    # Força formato JSON

  rescue_from ActiveRecord::RecordNotFound, with: :record_not_found
  rescue_from ActiveRecord::RecordInvalid, with: :record_invalid
  rescue_from ActionController::ParameterMissing, with: :parameter_missing

  def show_detailed_exceptions?
    false  # Previne páginas HTML de erro em development
  end

  private
    def set_default_format
      request.format = :json
    end

    def record_not_found(exception)
      render json: { error: "Record not found" }, status: :not_found
    end
    # ...
end
```

**Por que herdar de `ActionController::Base` e não `ActionController::API`?**

Rails oferece duas opções:
- `ActionController::API` - versão enxuta para APIs
- `ActionController::Base` - versão completa com views, cookies, sessions, etc.

Escolhemos `Base` porque:
1. Permite futuras features que precisem de sessions (autenticação, rate limiting)
2. Suporta Active Storage (que usa cookies para direct uploads)
3. Podemos adicionar endpoints de upload de arquivos facilmente
4. Overhead mínimo com configurações adequadas

Desabilitamos CSRF (`skip_forgery_protection`) pois APIs stateless não usam session cookies.

## Princípios Arquiteturais

### 1. Separation of Concerns
- Controllers conhecem HTTP e roteamento
- Models conhecem regras de negócio
- Jobs conhecem processamento assíncrono
- Concerns conhecem comportamentos específicos

### 2. Single Responsibility
- Cada controller tem uma única responsabilidade (um recurso REST)
- Cada concern encapsula um aspecto do comportamento
- Cada job executa uma única operação

### 3. DRY (Don't Repeat Yourself)
- Lógica compartilhada em concerns
- Error handling centralizado no `Api::BaseController`
- Bulk operations evitam loops de queries

### 4. Testabilidade
- Concerns podem ser testados isoladamente
- Controllers pequenos são mais fáceis de testar
- Jobs testáveis independentemente da camada de apresentação

### 5. Performance by Design
- Bulk inserts para operações em lote
- Índices únicos previnem duplicatas no banco (não na aplicação)
- Queries otimizadas com agregações SQL
- Background jobs para operações pesadas

### 6. Extensibilidade
- Fácil adicionar novos tipos de targets (polimorfismo)
- Fácil adicionar novos canais de notificação (concerns)
- Fácil trocar queue adapter (Active Job abstraction)
- Fácil adicionar novos recursos RESTful (convenção)

## Decisões Técnicas Resumidas

| Decisão | Escolha | Alternativa Considerada | Razão |
|---------|---------|------------------------|-------|
| Multi-tenancy | School como tenant principal | Tenant por subdomain | Simplicidade, todas queries filtradas por school_id |
| Targets | Polimorfismo (target_type/id) | Tabela por tipo | Flexibilidade, código DRY |
| Deliveries | Tabela persistente | Array de IDs | Rastreamento, estatísticas, auditoria |
| Duplicatas | Índices únicos no banco | Validação em Ruby | Performance, garantia de integridade |
| API Design | Recursos RESTful aninhados | Custom actions | Idiomático, escalável, semântica clara |
| Organização | Concerns com namespace | Fat models | Reusabilidade, testabilidade |
| Background Jobs | Active Job + Solid Queue | Sidekiq/Resque | Rails 8 built-in, zero dependencies externas |
| Bulk Operations | insert_all em batches | Saves individuais | Performance (4s → 100ms em testes) |
| Error Handling | rescue_from centralizado | Por controller | DRY, consistência de respostas |
| Base Controller | ActionController::Base | ActionController::API | Flexibilidade para features futuras |

## Referências

- [Rails Routing Guide - Nested Resources](https://guides.rubyonrails.org/routing.html#nested-resources)
- [Active Record Polymorphic Associations](https://guides.rubyonrails.org/association_basics.html#polymorphic-associations)
- [Active Job Basics](https://guides.rubyonrails.org/active_job_basics.html)
- [Rails Concerns](https://api.rubyonrails.org/classes/ActiveSupport/Concern.html)
- [Solid Queue](https://github.com/rails/solid_queue)

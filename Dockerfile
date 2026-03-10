# syntax=docker/dockerfile:1
# check=error=true

# Match Ruby version from .ruby-version
ARG RUBY_VERSION=3.4.4
FROM docker.io/library/ruby:$RUBY_VERSION-slim AS base

# Rails app lives here
WORKDIR /rails

# Set development environment
ENV RAILS_ENV="development" \
    BUNDLE_PATH="/usr/local/bundle" \
    BUNDLE_WITHOUT=""

# Install base packages and dependencies
# Combine layers to reduce image size
RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y \
    curl \
    libjemalloc2 \
    libvips \
    postgresql-client \
    build-essential \
    git \
    libpq-dev \
    libyaml-dev \
    pkg-config \
    vim \
    less \
    && rm -rf /var/lib/apt/lists /var/cache/apt/archives

# Create non-root user for security
# Using same UID/GID as production for consistency
RUN groupadd --system --gid 1000 rails && \
    useradd rails --uid 1000 --gid 1000 --create-home --shell /bin/bash

# Create necessary directories and set permissions
RUN mkdir -p /rails/tmp/pids \
    /rails/tmp/cache \
    /rails/log \
    /rails/storage \
    /rails/db \
    && chown -R rails:rails /rails

# Switch to non-root user
USER rails:rails

# Install bundler
RUN gem install bundler -v '~> 2.6'

# Copy Gemfile and Gemfile.lock first for better layer caching
# This layer will only rebuild when dependencies change
COPY --chown=rails:rails Gemfile Gemfile.lock ./

# Install gems
# Cache bundle install to speed up rebuilds
RUN bundle install && \
    rm -rf ~/.bundle/cache

# Copy the rest of the application
COPY --chown=rails:rails . .

# Precompile bootsnap code for faster boot times in development
RUN bundle exec bootsnap precompile app/ lib/ || true

# Expose port 3000 for Rails server
EXPOSE 3000

# Health check to ensure container is ready
HEALTHCHECK --interval=30s --timeout=3s --start-period=40s --retries=3 \
  CMD curl -f http://localhost:3000/up || exit 1

# Default command: start Rails server
# Can be overridden in docker-compose.yml or at runtime
CMD ["bundle", "exec", "rails", "server", "-b", "0.0.0.0"]

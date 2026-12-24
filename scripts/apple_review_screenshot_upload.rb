# frozen_string_literal: true

# Envia a "Captura de tela para revisão" de cada assinatura para a
# App Store Connect (substitui a que já estiver lá).
#
# Uso (normalmente chamado por scripts/apple_review_screenshot.sh):
#   ruby scripts/apple_review_screenshot_upload.rb PRODUCT_ID=arquivo.png [...]
#
# Chave da API da App Store Connect (mesmos nomes da pipeline):
#   APPSTORE_KEY_ID      ID da chave
#   APPSTORE_ISSUER_ID   Issuer ID
#   APPSTORE_KEY_PATH    caminho do arquivo .p8   (ou)
#   APPSTORE_KEY_BASE64  conteúdo do .p8 em base64
#   APPLE_APP_ID         ID do app (padrão: 6847125151)
#
# Só usa a biblioteca padrão do Ruby (sem gems).

require 'base64'
require 'digest'
require 'json'
require 'net/http'
require 'openssl'
require 'uri'

API = 'https://api.appstoreconnect.apple.com'
APP_ID = ENV.fetch('APPLE_APP_ID', '6847125151')

def fail!(message)
  warn "ERRO: #{message}"
  exit 1
end

def private_key
  if (path = ENV['APPSTORE_KEY_PATH']) && !path.empty?
    fail!("arquivo da chave não encontrado: #{path}") unless File.file?(path)
    return OpenSSL::PKey::EC.new(File.read(path))
  end
  if (b64 = ENV['APPSTORE_KEY_BASE64']) && !b64.empty?
    return OpenSSL::PKey::EC.new(Base64.decode64(b64))
  end

  fail!('defina APPSTORE_KEY_PATH ou APPSTORE_KEY_BASE64')
end

def b64url(data)
  Base64.urlsafe_encode64(data, padding: false)
end

# JWT ES256 da App Store Connect (vale 15 minutos).
def token
  @token = nil if @token_at && Time.now - @token_at > 600
  @token ||= begin
    key_id = ENV['APPSTORE_KEY_ID'].to_s
    issuer = ENV['APPSTORE_ISSUER_ID'].to_s
    fail!('defina APPSTORE_KEY_ID e APPSTORE_ISSUER_ID') if key_id.empty? || issuer.empty?

    @token_at = Time.now
    header = { alg: 'ES256', kid: key_id, typ: 'JWT' }
    payload = { iss: issuer, iat: Time.now.to_i, exp: Time.now.to_i + 900, aud: 'appstoreconnect-v1' }
    input = "#{b64url(header.to_json)}.#{b64url(payload.to_json)}"
    der = private_key.sign(OpenSSL::Digest.new('SHA256'), input)
    r, s = OpenSSL::ASN1.decode(der).value.map { |v| v.value.to_s(2).rjust(32, "\0")[-32, 32] }
    "#{input}.#{b64url(r + s)}"
  end
end

def request(method, path, body = nil)
  uri = URI(path.start_with?('http') ? path : API + path)
  req = Net::HTTP.const_get(method.capitalize).new(uri)
  req['Authorization'] = "Bearer #{token}"
  if body
    req['Content-Type'] = 'application/json'
    req.body = body.to_json
  end
  res = Net::HTTP.start(uri.host, uri.port, use_ssl: true) { |http| http.request(req) }
  return nil if res.code == '404' && method == 'get'
  unless res.code.start_with?('2')
    detail = begin
      JSON.parse(res.body)['errors']&.map { |e| e['detail'] || e['title'] }&.join('; ')
    rescue StandardError
      res.body
    end
    fail!("#{method.upcase} #{uri.path} -> HTTP #{res.code}: #{detail}")
  end
  res.body.to_s.empty? ? {} : JSON.parse(res.body)
end

# Assinaturas do app, por Product ID.
def subscriptions
  groups = request('get', "/v1/apps/#{APP_ID}/subscriptionGroups?include=subscriptions&limit=50&limit[subscriptions]=50")
  (groups['included'] || []).select { |i| i['type'] == 'subscriptions' }
                            .to_h { |s| [s['attributes']['productId'], s] }
end

def upload_bytes(operations, bytes)
  operations.each do |op|
    uri = URI(op['url'])
    req = Net::HTTP.const_get(op['method'].capitalize).new(uri)
    (op['requestHeaders'] || []).each { |h| req[h['name']] = h['value'] }
    req.body = bytes.byteslice(op['offset'], op['length'])
    res = Net::HTTP.start(uri.host, uri.port, use_ssl: true) { |http| http.request(req) }
    fail!("envio do arquivo -> HTTP #{res.code}") unless res.code.start_with?('2')
  end
end

def replace_screenshot(subscription, file)
  sub_id = subscription['id']
  name = subscription['attributes']['name']
  bytes = File.binread(file)

  current = request('get', "/v1/subscriptions/#{sub_id}/appStoreReviewScreenshot")
  if current && current['data']
    request('delete', "/v1/subscriptionAppStoreReviewScreenshots/#{current['data']['id']}")
    puts "  #{name}: captura antiga removida"
  end

  created = request('post', '/v1/subscriptionAppStoreReviewScreenshots', {
    data: {
      type: 'subscriptionAppStoreReviewScreenshots',
      attributes: { fileName: File.basename(file), fileSize: bytes.bytesize },
      relationships: { subscription: { data: { type: 'subscriptions', id: sub_id } } }
    }
  })['data']
  upload_bytes(created['attributes']['uploadOperations'], bytes)
  request('patch', "/v1/subscriptionAppStoreReviewScreenshots/#{created['id']}", {
    data: {
      type: 'subscriptionAppStoreReviewScreenshots',
      id: created['id'],
      attributes: { uploaded: true, sourceFileChecksum: Digest::MD5.hexdigest(bytes) }
    }
  })

  # A Apple processa a imagem em alguns segundos.
  state = nil
  20.times do
    sleep 3
    shot = request('get', "/v1/subscriptionAppStoreReviewScreenshots/#{created['id']}")
    state = shot.dig('data', 'attributes', 'assetDeliveryState', 'state')
    break if %w[COMPLETE FAILED].include?(state)
  end
  fail!("#{name}: a Apple recusou a imagem (#{state})") unless state == 'COMPLETE'

  sub = request('get', "/v1/subscriptions/#{sub_id}")
  puts "  #{name}: captura enviada. Status da assinatura: #{sub.dig('data', 'attributes', 'state')}"
end

pairs = ARGV.map { |arg| arg.split('=', 2) }
fail!('uso: apple_review_screenshot_upload.rb PRODUCT_ID=arquivo.png [...]') if pairs.empty? || pairs.any? { |p| p.size != 2 }

all = subscriptions
pairs.each do |product_id, file|
  fail!("arquivo não encontrado: #{file}") unless File.file?(file)
  sub = all[product_id] || fail!("assinatura #{product_id} não existe no app #{APP_ID}")
  replace_screenshot(sub, file)
end

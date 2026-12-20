JaaAiBilling::Engine.routes.draw do
  get "/balance" => "billing#show"
  post "/checkout" => "billing#checkout"
  post "/verify" => "billing#verify"
end

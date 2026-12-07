suppressMessages({library(igraph); library(manynet)})
set.seed(20261207); n<-12;K<-3
mats<-list()
for (k in 1:K){p<-c(0.18,0.3,0.12)[k]; m<-matrix(rbinom(n*n,1,p),n,n); diag(m)<-0; m[lower.tri(m)]<-t(m)[lower.tri(m)]; mats[[k]]<-m}
m2<-mats[[2]]; m2[]<-ifelse(runif(n*n)<0.6,mats[[1]],mats[[2]]); diag(m2)<-0; m2[lower.tri(m2)]<-t(m2)[lower.tri(m2)]; mats[[2]]<-m2
el<-do.call(rbind, lapply(1:K, function(k){e<-as_edgelist(graph_from_adjacency_matrix(mats[[k]],mode="undirected"));data.frame(from=e[,1],to=e[,2],layer=paste0("L",k))}))
g<-as_igraph(as_tidygraph(graph_from_data_frame(el,directed=FALSE,vertices=data.frame(name=1:n))))
print(is_multiplex(g))
for (r in c("max","min","sum")) { a<-to_aggregated(g, over="layer", rule=r); cat(r, "edges", igraph::ecount(a), "wsum", if(!is.null(E(a)$weight)) sum(E(a)$weight) else NA, "\n") }
